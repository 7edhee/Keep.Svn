import type { DocumentFolder, StoredDocument } from '../models/storedDocument';

const DB_NAME = 'keep_svn_vault';
const DB_VERSION = 2;
const DOCS_STORE = 'documents';
const FILES_STORE = 'files';
const FOLDERS_STORE = 'folders';

function sanitizeFileName(name: string): string {
  const cleaned = name.replace(/[^a-zA-Z0-9._-]+/g, '_');
  const trimmed = cleaned.replace(/^_+|_+$/g, '');
  return trimmed.length === 0 ? 'file' : trimmed;
}

function generateId(): string {
  const now = Date.now() * 1000;
  const rnd = Math.floor(Math.random() * 0x7fffffff);
  return `${now}_${rnd}`;
}

export interface AddBytesInput {
  originalName: string;
  bytes: Uint8Array;
  mimeType?: string | null;
  title?: string | null;
  tags?: string[];
  note?: string | null;
  category?: string | null;
  folderId?: string | null;
}

/**
 * Offline, browser-private document vault backed by IndexedDB.
 * Falls back to an in-memory store if IndexedDB is blocked in the environment.
 */
export class DocumentStore {
  private memoryDocs = new Map<string, StoredDocument>();
  private memoryFiles = new Map<string, Uint8Array>();
  private memoryFolders = new Map<string, DocumentFolder>();
  private dbPromise: Promise<IDBDatabase | null> | null = null;

  private openDb(): Promise<IDBDatabase | null> {
    if (this.dbPromise) return this.dbPromise;
    if (typeof indexedDB === 'undefined') {
      this.dbPromise = Promise.resolve(null);
      return this.dbPromise;
    }

    this.dbPromise = new Promise((resolve) => {
      try {
        const request = indexedDB.open(DB_NAME, DB_VERSION);
        request.onupgradeneeded = () => {
          const db = request.result;
          if (!db.objectStoreNames.contains(DOCS_STORE)) {
            db.createObjectStore(DOCS_STORE, { keyPath: 'id' });
          }
          if (!db.objectStoreNames.contains(FILES_STORE)) {
            db.createObjectStore(FILES_STORE);
          }
          if (!db.objectStoreNames.contains(FOLDERS_STORE)) {
            db.createObjectStore(FOLDERS_STORE, { keyPath: 'id' });
          }
        };
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => resolve(null);
      } catch {
        resolve(null);
      }
    });
    return this.dbPromise;
  }

  async list(): Promise<StoredDocument[]> {
    const db = await this.openDb();
    let docs: StoredDocument[];
    if (!db) {
      docs = Array.from(this.memoryDocs.values());
    } else {
      docs = await new Promise<StoredDocument[]>((resolve) => {
        try {
          const tx = db.transaction(DOCS_STORE, 'readonly');
          const store = tx.objectStore(DOCS_STORE);
          const req = store.getAll();
          req.onsuccess = () => resolve((req.result as StoredDocument[]) ?? []);
          req.onerror = () => resolve([]);
        } catch {
          resolve([]);
        }
      });
    }
    return docs.sort(
      (a, b) => new Date(b.addedAt).getTime() - new Date(a.addedAt).getTime(),
    );
  }

  async listFolders(): Promise<DocumentFolder[]> {
    const db = await this.openDb();
    let folders: DocumentFolder[];
    if (!db) {
      folders = Array.from(this.memoryFolders.values());
    } else {
      folders = await new Promise<DocumentFolder[]>((resolve) => {
        try {
          const tx = db.transaction(FOLDERS_STORE, 'readonly');
          const store = tx.objectStore(FOLDERS_STORE);
          const req = store.getAll();
          req.onsuccess = () => resolve((req.result as DocumentFolder[]) ?? []);
          req.onerror = () => resolve([]);
        } catch {
          resolve([]);
        }
      });
    }
    return folders.sort((a, b) => a.name.localeCompare(b.name));
  }

  async createFolder(name: string): Promise<DocumentFolder> {
    const cleanName = name.trim().length === 0 ? 'Untitled' : name.trim();
    const nowIso = new Date().toISOString();
    const folder: DocumentFolder = {
      id: generateId(),
      name: cleanName,
      createdAt: nowIso,
      updatedAt: nowIso,
    };

    const db = await this.openDb();
    if (!db) {
      this.memoryFolders.set(folder.id, folder);
      return folder;
    }

    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction(FOLDERS_STORE, 'readwrite');
      tx.objectStore(FOLDERS_STORE).put(folder);
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error ?? new Error('Failed to create folder'));
    });

    return folder;
  }

  async renameFolder(id: string, name: string): Promise<DocumentFolder | null> {
    const cleanName = name.trim();
    if (cleanName.length === 0) return null;

    const db = await this.openDb();
    if (!db) {
      const existing = this.memoryFolders.get(id);
      if (!existing) return null;
      const updated: DocumentFolder = {
        ...existing,
        name: cleanName,
        updatedAt: new Date().toISOString(),
      };
      this.memoryFolders.set(id, updated);
      return updated;
    }

    const folders = await this.listFolders();
    const existing = folders.find((f) => f.id === id);
    if (!existing) return null;
    const updated: DocumentFolder = {
      ...existing,
      name: cleanName,
      updatedAt: new Date().toISOString(),
    };

    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction(FOLDERS_STORE, 'readwrite');
      tx.objectStore(FOLDERS_STORE).put(updated);
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error ?? new Error('Failed to rename folder'));
    });

    return updated;
  }

  async deleteFolder(id: string): Promise<void> {
    const docs = await this.list();
    const affected = docs.filter((d) => d.folderId === id);

    const db = await this.openDb();
    if (!db) {
      for (const doc of affected) {
        this.memoryDocs.set(doc.id, { ...doc, folderId: null });
      }
      this.memoryFolders.delete(id);
      return;
    }

    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction([FOLDERS_STORE, DOCS_STORE], 'readwrite');
      tx.objectStore(FOLDERS_STORE).delete(id);
      const docStore = tx.objectStore(DOCS_STORE);
      for (const doc of affected) {
        docStore.put({
          ...doc,
          folderId: null,
          updatedAt: new Date().toISOString(),
        });
      }
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error ?? new Error('Failed to delete folder'));
    });
  }

  async addBytes(input: AddBytesInput): Promise<StoredDocument> {
    const id = generateId();
    const safeOriginal = sanitizeFileName(input.originalName);
    const storedFileName = `${id}__${safeOriginal}`;
    const nowIso = new Date().toISOString();

    const doc: StoredDocument = {
      id,
      title:
        !input.title || input.title.trim().length === 0
          ? input.originalName
          : input.title.trim(),
      storedFileName,
      originalName: input.originalName,
      mimeType: input.mimeType ?? null,
      sizeBytes: input.bytes.byteLength,
      addedAt: nowIso,
      updatedAt: nowIso,
      tags: input.tags ? [...input.tags] : [],
      note: input.note ?? null,
      category: input.category ?? null,
      folderId: input.folderId ?? null,
    };

    const db = await this.openDb();
    if (!db) {
      this.memoryDocs.set(id, doc);
      this.memoryFiles.set(storedFileName, input.bytes);
      return doc;
    }

    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction([DOCS_STORE, FILES_STORE], 'readwrite');
      tx.objectStore(FILES_STORE).put(input.bytes, storedFileName);
      tx.objectStore(DOCS_STORE).put(doc);
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error ?? new Error('Failed to store document'));
    });

    return doc;
  }

  async addNote(
    title: string,
    content: string,
    folderId: string | null = null,
  ): Promise<StoredDocument> {
    const safeTitle = title.trim().length === 0 ? 'note' : title.trim();
    const fileName = `${sanitizeFileName(safeTitle)}.txt`;
    const bytes = new TextEncoder().encode(content);
    return this.addBytes({
      originalName: fileName,
      bytes,
      mimeType: 'text/plain',
      title: safeTitle,
      folderId,
    });
  }

  async readBytes(doc: StoredDocument): Promise<Uint8Array> {
    const db = await this.openDb();
    if (!db) {
      return this.memoryFiles.get(doc.storedFileName) ?? new Uint8Array();
    }
    return new Promise<Uint8Array>((resolve, reject) => {
      const tx = db.transaction(FILES_STORE, 'readonly');
      const req = tx.objectStore(FILES_STORE).get(doc.storedFileName);
      req.onsuccess = () => {
        const res = req.result;
        if (res instanceof Uint8Array) {
          resolve(res);
        } else if (res instanceof ArrayBuffer) {
          resolve(new Uint8Array(res));
        } else {
          resolve(new Uint8Array());
        }
      };
      req.onerror = () => reject(req.error ?? new Error('Failed to read file bytes'));
    });
  }

  async readText(doc: StoredDocument): Promise<string> {
    const bytes = await this.readBytes(doc);
    return new TextDecoder().decode(bytes);
  }

  private async update(
    id: string,
    mutate: (doc: StoredDocument) => StoredDocument,
  ): Promise<StoredDocument | null> {
    const db = await this.openDb();
    if (!db) {
      const existing = this.memoryDocs.get(id);
      if (!existing) return null;
      const updated = mutate({
        ...existing,
        updatedAt: new Date().toISOString(),
      });
      this.memoryDocs.set(id, updated);
      return updated;
    }

    const docs = await this.list();
    const existing = docs.find((d) => d.id === id);
    if (!existing) return null;
    const updated = mutate({
      ...existing,
      updatedAt: new Date().toISOString(),
    });

    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction(DOCS_STORE, 'readwrite');
      tx.objectStore(DOCS_STORE).put(updated);
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error ?? new Error('Failed to update document'));
    });
    return updated;
  }

  rename(id: string, newTitle: string): Promise<StoredDocument | null> {
    return this.update(id, (d) => ({ ...d, title: newTitle }));
  }

  setTags(id: string, tags: string[]): Promise<StoredDocument | null> {
    return this.update(id, (d) => ({ ...d, tags: [...tags] }));
  }

  setNote(id: string, note: string | null): Promise<StoredDocument | null> {
    return this.update(id, (d) => ({ ...d, note }));
  }

  setCategory(id: string, category: string | null): Promise<StoredDocument | null> {
    return this.update(id, (d) => ({ ...d, category }));
  }

  setFolder(id: string, folderId: string | null): Promise<StoredDocument | null> {
    return this.update(id, (d) => ({ ...d, folderId }));
  }

  async delete(id: string): Promise<void> {
    const db = await this.openDb();
    if (!db) {
      const doc = this.memoryDocs.get(id);
      if (doc) {
        this.memoryFiles.delete(doc.storedFileName);
      }
      this.memoryDocs.delete(id);
      return;
    }

    const docs = await this.list();
    const doc = docs.find((d) => d.id === id);
    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction([DOCS_STORE, FILES_STORE], 'readwrite');
      tx.objectStore(DOCS_STORE).delete(id);
      if (doc) {
        tx.objectStore(FILES_STORE).delete(doc.storedFileName);
      }
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error ?? new Error('Failed to delete document'));
    });
  }

  async clear(): Promise<void> {
    const db = await this.openDb();
    if (!db) {
      this.memoryDocs.clear();
      this.memoryFiles.clear();
      this.memoryFolders.clear();
      return;
    }
    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction(
        [DOCS_STORE, FILES_STORE, FOLDERS_STORE],
        'readwrite',
      );
      tx.objectStore(DOCS_STORE).clear();
      tx.objectStore(FILES_STORE).clear();
      tx.objectStore(FOLDERS_STORE).clear();
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error ?? new Error('Failed to clear vault'));
    });
  }

  async totalBytes(): Promise<number> {
    const docs = await this.list();
    return docs.reduce((sum, d) => sum + d.sizeBytes, 0);
  }
}

export const documentStore = new DocumentStore();
