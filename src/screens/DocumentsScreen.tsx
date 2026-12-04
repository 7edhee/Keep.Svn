import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  ArrowLeft,
  Check,
  ChevronRight,
  File as FileIcon,
  FilePlus2,
  FileText,
  Folder,
  FolderPlus,
  Image as ImageIcon,
  MoreVertical,
  Paperclip,
  Plus,
  Search,
  X,
} from 'lucide-react';
import { BottomSheet, ModalDialog } from '../components/ModalDialog';
import {
  type DocumentFolder,
  type StoredDocument,
  formatBytes,
  isImageDocument,
  isTextDocument,
} from '../models/storedDocument';
import { type DocumentStore } from '../services/documentStore';

interface DocumentsScreenProps {
  store: DocumentStore;
  autoAddMode?: 'sheet' | 'file' | 'note' | 'folder';
  initialFolderId?: string | null;
  onBack: () => void;
  onOpenDocument: (doc: StoredDocument) => void;
  onVaultChanged: () => void;
  onNotify: (msg: string) => void;
}

export function DocumentsScreen({
  store,
  autoAddMode,
  initialFolderId = null,
  onBack,
  onOpenDocument,
  onVaultChanged,
  onNotify,
}: DocumentsScreenProps) {
  const [docs, setDocs] = useState<StoredDocument[]>([]);
  const [folders, setFolders] = useState<DocumentFolder[]>([]);
  const [activeFolderId, setActiveFolderId] = useState<string | null>(
    initialFolderId,
  );
  const [loading, setLoading] = useState(true);
  const [query, setQuery] = useState('');
  const [activeCategory, setActiveCategory] = useState<string>('All');
  const [addSheetOpen, setAddSheetOpen] = useState(false);
  const [newNoteOpen, setNewNoteOpen] = useState(false);
  const [noteTitle, setNoteTitle] = useState('');
  const [noteBody, setNoteBody] = useState('');

  // Folder modals
  const [newFolderOpen, setNewFolderOpen] = useState(false);
  const [newFolderName, setNewFolderName] = useState('');
  const [folderMenuOpenId, setFolderMenuOpenId] = useState<string | null>(null);
  const [renameFolderTarget, setRenameFolderTarget] =
    useState<DocumentFolder | null>(null);
  const [renameFolderValue, setRenameFolderValue] = useState('');
  const [deleteFolderTarget, setDeleteFolderTarget] =
    useState<DocumentFolder | null>(null);

  // Document modals
  const [menuOpenDocId, setMenuOpenDocId] = useState<string | null>(null);
  const [moveTarget, setMoveTarget] = useState<StoredDocument | null>(null);
  const [inlineFolderName, setInlineFolderName] = useState('');
  const [renameTarget, setRenameTarget] = useState<StoredDocument | null>(null);
  const [renameValue, setRenameValue] = useState('');
  const [tagsTarget, setTagsTarget] = useState<StoredDocument | null>(null);
  const [tagsValue, setTagsValue] = useState('');
  const [categoryTarget, setCategoryTarget] = useState<StoredDocument | null>(
    null,
  );
  const [categoryValue, setCategoryValue] = useState('');
  const [docNoteTarget, setDocNoteTarget] = useState<StoredDocument | null>(
    null,
  );
  const [docNoteValue, setDocNoteValue] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<StoredDocument | null>(null);

  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const handledAutoAdd = useRef(false);

  const reload = useCallback(async () => {
    const [items, loadedFolders] = await Promise.all([
      store.list(),
      store.listFolders(),
    ]);
    setDocs(items);
    setFolders(loadedFolders);
    setLoading(false);
  }, [store]);

  useEffect(() => {
    setActiveFolderId(initialFolderId);
  }, [initialFolderId]);

  useEffect(() => {
    reload().then(() => {
      if (handledAutoAdd.current || !autoAddMode) return;
      handledAutoAdd.current = true;
      if (autoAddMode === 'note') {
        setNoteTitle('');
        setNoteBody('');
        setNewNoteOpen(true);
      } else if (autoAddMode === 'file') {
        fileInputRef.current?.click();
      } else if (autoAddMode === 'folder') {
        setNewFolderName('');
        setNewFolderOpen(true);
      } else {
        setAddSheetOpen(true);
      }
    });
  }, [reload, autoAddMode]);

  useEffect(() => {
    if (!menuOpenDocId && !folderMenuOpenId) return;
    const handleClickOutside = () => {
      setMenuOpenDocId(null);
      setFolderMenuOpenId(null);
    };
    window.addEventListener('click', handleClickOutside);
    return () => window.removeEventListener('click', handleClickOutside);
  }, [menuOpenDocId, folderMenuOpenId]);

  const folderMap = useMemo(() => {
    const map = new Map<string, DocumentFolder>();
    for (const f of folders) map.set(f.id, f);
    return map;
  }, [folders]);

  const currentFolder = activeFolderId
    ? folderMap.get(activeFolderId) ?? null
    : null;

  useEffect(() => {
    if (activeFolderId && !loading && !folderMap.has(activeFolderId)) {
      setActiveFolderId(null);
    }
  }, [activeFolderId, loading, folderMap]);

  const folderStats = useMemo(() => {
    const stats = new Map<string, { count: number; bytes: number }>();
    for (const d of docs) {
      if (!d.folderId) continue;
      const prev = stats.get(d.folderId) ?? { count: 0, bytes: 0 };
      stats.set(d.folderId, {
        count: prev.count + 1,
        bytes: prev.bytes + d.sizeBytes,
      });
    }
    return stats;
  }, [docs]);

  const scopedDocs = useMemo(() => {
    const q = query.trim();
    if (activeFolderId) {
      return docs.filter((d) => d.folderId === activeFolderId);
    }
    // At root: search across all folders, otherwise show unfiled root documents
    if (q.length > 0) return docs;
    return docs.filter((d) => !d.folderId);
  }, [docs, activeFolderId, query]);

  const categories = useMemo(() => {
    const set = new Set<string>();
    for (const d of scopedDocs) {
      if (d.category && d.category.trim().length > 0) {
        set.add(d.category.trim());
      }
    }
    return ['All', ...Array.from(set).sort((a, b) => a.localeCompare(b))];
  }, [scopedDocs]);

  useEffect(() => {
    if (!categories.includes(activeCategory)) {
      setActiveCategory('All');
    }
  }, [categories, activeCategory]);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return scopedDocs.filter((d) => {
      if (
        activeCategory !== 'All' &&
        (d.category ?? '').trim() !== activeCategory
      ) {
        return false;
      }
      if (!q) return true;
      const inTitle = d.title.toLowerCase().includes(q);
      const inName = d.originalName.toLowerCase().includes(q);
      const inNote = (d.note ?? '').toLowerCase().includes(q);
      const inCategory = (d.category ?? '').toLowerCase().includes(q);
      const inTags = d.tags.some((t) => t.toLowerCase().includes(q));
      const folderName = d.folderId
        ? (folderMap.get(d.folderId)?.name ?? '').toLowerCase()
        : '';
      const inFolder = folderName.includes(q);
      return inTitle || inName || inNote || inCategory || inTags || inFolder;
    });
  }, [scopedDocs, query, activeCategory, folderMap]);

  const handleFilesSelected = async (fileList: FileList | null) => {
    if (!fileList || fileList.length === 0) return;
    try {
      for (const file of Array.from(fileList)) {
        const buf = await file.arrayBuffer();
        await store.addBytes({
          originalName: file.name || 'file',
          bytes: new Uint8Array(buf),
          mimeType: file.type || null,
          folderId: activeFolderId,
        });
      }
      await reload();
      onVaultChanged();
    } catch (err) {
      onNotify(
        `Could not add file: ${err instanceof Error ? err.message : String(err)}`,
      );
    }
  };

  const handleCreateNote = async () => {
    const title = noteTitle.trim().length === 0 ? 'note' : noteTitle.trim();
    await store.addNote(title, noteBody, activeFolderId);
    setNewNoteOpen(false);
    setNoteTitle('');
    setNoteBody('');
    await reload();
    onVaultChanged();
  };

  const handleCreateFolder = async () => {
    const clean = newFolderName.trim();
    if (clean.length === 0) return;
    await store.createFolder(clean);
    setNewFolderOpen(false);
    setNewFolderName('');
    await reload();
    onVaultChanged();
  };

  const handleSaveRenameFolder = async () => {
    if (!renameFolderTarget) return;
    const clean = renameFolderValue.trim();
    if (clean.length > 0) {
      await store.renameFolder(renameFolderTarget.id, clean);
      await reload();
      onVaultChanged();
    }
    setRenameFolderTarget(null);
  };

  const handleConfirmDeleteFolder = async () => {
    if (!deleteFolderTarget) return;
    if (activeFolderId === deleteFolderTarget.id) {
      setActiveFolderId(null);
    }
    await store.deleteFolder(deleteFolderTarget.id);
    setDeleteFolderTarget(null);
    await reload();
    onVaultChanged();
  };

  const handleMoveToFolder = async (folderId: string | null) => {
    if (!moveTarget) return;
    await store.setFolder(moveTarget.id, folderId);
    setMoveTarget(null);
    setInlineFolderName('');
    await reload();
    onVaultChanged();
  };

  const handleCreateAndMoveFolder = async () => {
    if (!moveTarget) return;
    const clean = inlineFolderName.trim();
    if (clean.length === 0) return;
    const created = await store.createFolder(clean);
    await store.setFolder(moveTarget.id, created.id);
    setMoveTarget(null);
    setInlineFolderName('');
    await reload();
    onVaultChanged();
  };

  const handleSaveRename = async () => {
    if (!renameTarget) return;
    const next = renameValue.trim();
    if (next.length > 0) {
      await store.rename(renameTarget.id, next);
      await reload();
      onVaultChanged();
    }
    setRenameTarget(null);
  };

  const handleSaveTags = async () => {
    if (!tagsTarget) return;
    const tags = tagsValue
      .split(',')
      .map((t) => t.trim())
      .filter((t) => t.length > 0);
    await store.setTags(tagsTarget.id, tags);
    setTagsTarget(null);
    await reload();
    onVaultChanged();
  };

  const handleSaveCategory = async () => {
    if (!categoryTarget) return;
    const next = categoryValue.trim();
    await store.setCategory(categoryTarget.id, next.length > 0 ? next : null);
    setCategoryTarget(null);
    await reload();
    onVaultChanged();
  };

  const handleSaveDocNote = async () => {
    if (!docNoteTarget) return;
    const next = docNoteValue.trim();
    await store.setNote(docNoteTarget.id, next.length > 0 ? next : null);
    setDocNoteTarget(null);
    await reload();
    onVaultChanged();
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    await store.delete(deleteTarget.id);
    setDeleteTarget(null);
    await reload();
    onVaultChanged();
  };

  const renderDocIcon = (doc: StoredDocument) => {
    if (isImageDocument(doc))
      return <ImageIcon className="h-4 w-4 text-[#E04726]" />;
    if (isTextDocument(doc))
      return <FileText className="h-4 w-4 text-[#111111] dark:text-white" />;
    return <FileIcon className="h-4 w-4 text-[#737373] dark:text-white/55" />;
  };

  const formatSubtitle = (doc: StoredDocument) => {
    const parts = [formatBytes(doc.sizeBytes)];
    if (!activeFolderId && doc.folderId) {
      const fName = folderMap.get(doc.folderId)?.name;
      if (fName) parts.push(fName);
    }
    if (doc.tags.length > 0) parts.push(doc.tags.join(', '));
    if (doc.category && doc.category.length > 0) parts.push(doc.category);
    return parts.join(' · ');
  };

  const showFoldersSection =
    !activeFolderId && query.trim().length === 0 && folders.length > 0;

  return (
    <div className="relative flex h-full flex-col bg-[#f7f7f7] text-[#111111] transition-colors duration-200 dark:bg-[#111215] dark:text-[#f5f5f7]">
      <header className="flex h-14 shrink-0 items-center justify-between gap-2 border-b border-black/8 px-3 dark:border-white/10">
        <div className="flex min-w-0 items-center gap-1.5">
          <button
            type="button"
            onClick={() => {
              if (activeFolderId) {
                setActiveFolderId(null);
                setQuery('');
              } else {
                onBack();
              }
            }}
            aria-label="Back"
            className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#111111]/75 transition-colors hover:bg-black/5 dark:text-white/75 dark:hover:bg-white/10"
          >
            <ArrowLeft className="h-5 w-5" />
          </button>
          <h1 className="truncate text-base font-bold tracking-tight">
            {currentFolder ? currentFolder.name : 'Documents'}
          </h1>
        </div>

        <div className="flex shrink-0 items-center gap-1">
          {!activeFolderId && (
            <button
              type="button"
              onClick={() => {
                setNewFolderName('');
                setNewFolderOpen(true);
              }}
              title="New folder"
              aria-label="New folder"
              className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#111111]/75 transition-colors hover:bg-black/5 dark:text-white/75 dark:hover:bg-white/10"
            >
              <FolderPlus className="h-4.5 w-4.5" />
            </button>
          )}
          <span className="pr-2 text-xs font-medium text-[#737373] tabular-nums dark:text-white/50">
            {activeFolderId
              ? scopedDocs.length
              : docs.length}
          </span>
        </div>
      </header>

      <main className="flex-1 overflow-y-auto px-4 pb-24 pt-4">
        <div className="relative mb-3">
          <Search className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-[#8a8a8f] dark:text-white/40" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder={
              currentFolder ? `Search in ${currentFolder.name}` : 'Search'
            }
            aria-label="Search documents"
            className="h-10 w-full rounded-full border border-black/10 bg-white pl-10 pr-9 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#1a1c21] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
          />
          {query && (
            <button
              type="button"
              onClick={() => setQuery('')}
              aria-label="Clear search"
              className="absolute right-2 top-1/2 flex h-7 w-7 -translate-y-1/2 items-center justify-center rounded-full text-[#737373] hover:text-[#111111] dark:text-white/55 dark:hover:text-white"
            >
              <X className="h-3.5 w-3.5" />
            </button>
          )}
        </div>

        {categories.length > 1 && (
          <div className="mb-3 flex items-center gap-1.5 overflow-x-auto pb-1">
            {categories.map((cat) => {
              const selected = cat === activeCategory;
              return (
                <button
                  key={cat}
                  type="button"
                  onClick={() => setActiveCategory(cat)}
                  className={`min-h-[32px] shrink-0 whitespace-nowrap rounded-full px-3.5 text-xs transition-colors ${
                    selected
                      ? 'bg-[#111111] font-semibold text-white dark:bg-white dark:text-[#111111]'
                      : 'text-[#666666] hover:bg-black/5 hover:text-[#111111] dark:text-white/60 dark:hover:bg-white/10 dark:hover:text-white'
                  }`}
                >
                  {cat}
                </button>
              );
            })}
          </div>
        )}

        {loading ? (
          <div className="flex min-h-[220px] items-center justify-center">
            <div className="h-6 w-6 animate-spin rounded-full border-2 border-[#111111] border-t-transparent dark:border-white dark:border-t-transparent" />
          </div>
        ) : (
          <div className="space-y-5">
            {showFoldersSection && (
              <section>
                <div className="mb-1 flex items-center justify-between px-0.5 text-xs font-medium text-[#737373] dark:text-white/50">
                  <span>Folders</span>
                  <span className="tabular-nums">{folders.length}</span>
                </div>
                <div className="divide-y divide-black/8 dark:divide-white/10">
                  {folders.map((folder) => {
                    const stat = folderStats.get(folder.id) ?? {
                      count: 0,
                      bytes: 0,
                    };
                    return (
                      <div
                        key={folder.id}
                        className="relative flex min-h-[58px] items-center gap-2 py-2"
                      >
                        <button
                          type="button"
                          onClick={() => {
                            setQuery('');
                            setActiveFolderId(folder.id);
                          }}
                          className="flex min-w-0 flex-1 items-center gap-3 text-left"
                        >
                          <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#E3E1DB] dark:bg-white/10">
                            <Folder className="h-4 w-4 text-[#111111] dark:text-white" />
                          </div>
                          <div className="min-w-0 flex-1">
                            <div className="truncate text-sm font-semibold text-[#111111] dark:text-white">
                              {folder.name}
                            </div>
                            <div className="mt-0.5 truncate text-xs text-[#737373] tabular-nums dark:text-white/50">
                              {stat.count} {stat.count === 1 ? 'doc' : 'docs'} ·{' '}
                              {formatBytes(stat.bytes)}
                            </div>
                          </div>
                          <ChevronRight className="h-4 w-4 shrink-0 text-[#9a9aa0] dark:text-white/35" />
                        </button>

                        <div className="relative shrink-0">
                          <button
                            type="button"
                            aria-label={`Actions for folder ${folder.name}`}
                            onClick={(e) => {
                              e.stopPropagation();
                              setMenuOpenDocId(null);
                              setFolderMenuOpenId((prev) =>
                                prev === folder.id ? null : folder.id,
                              );
                            }}
                            className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#737373] transition-colors hover:bg-black/5 hover:text-[#111111] dark:text-white/50 dark:hover:bg-white/10 dark:hover:text-white"
                          >
                            <MoreVertical className="h-4 w-4" />
                          </button>

                          {folderMenuOpenId === folder.id && (
                            <div
                              onClick={(e) => e.stopPropagation()}
                              className="absolute right-0 top-11 z-40 w-36 rounded-2xl border border-black/10 bg-white py-1 shadow-[0_16px_36px_rgba(0,0,0,0.12)] dark:border-white/12 dark:bg-[#1a1c21] dark:shadow-[0_16px_36px_rgba(0,0,0,0.45)]"
                            >
                              <button
                                type="button"
                                onClick={() => {
                                  setFolderMenuOpenId(null);
                                  setRenameFolderTarget(folder);
                                  setRenameFolderValue(folder.name);
                                }}
                                className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                              >
                                Rename
                              </button>
                              <button
                                type="button"
                                onClick={() => {
                                  setFolderMenuOpenId(null);
                                  setDeleteFolderTarget(folder);
                                }}
                                className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#E04726] hover:bg-red-500/10"
                              >
                                Delete
                              </button>
                            </div>
                          )}
                        </div>
                      </div>
                    );
                  })}
                </div>
              </section>
            )}

            <section>
              {showFoldersSection && (
                <div className="mb-1 flex items-center justify-between px-0.5 text-xs font-medium text-[#737373] dark:text-white/50">
                  <span>Unfiled</span>
                  <span className="tabular-nums">{filtered.length}</span>
                </div>
              )}

              {filtered.length === 0 ? (
                <div className="flex min-h-[180px] items-center justify-center text-xs text-[#737373] dark:text-white/50">
                  {activeFolderId
                    ? 'Folder is empty. Tap + to add.'
                    : docs.length === 0 && folders.length === 0
                      ? 'No documents yet. Tap + to add.'
                      : query.trim().length > 0
                        ? 'No matches.'
                        : 'No unfiled documents.'}
                </div>
              ) : (
                <div className="divide-y divide-black/8 dark:divide-white/10">
                  {filtered.map((doc) => (
                    <div
                      key={doc.id}
                      className="relative flex min-h-[60px] items-center gap-2 py-2"
                    >
                      <button
                        type="button"
                        onClick={() => onOpenDocument(doc)}
                        className="flex min-w-0 flex-1 items-center gap-3 text-left"
                      >
                        <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#EAE9E4] dark:bg-white/10">
                          {renderDocIcon(doc)}
                        </div>
                        <div className="min-w-0 flex-1">
                          <div className="truncate text-sm font-semibold text-[#111111] dark:text-white">
                            {doc.title}
                          </div>
                          <div className="mt-0.5 truncate text-xs text-[#737373] tabular-nums dark:text-white/50">
                            {formatSubtitle(doc)}
                          </div>
                        </div>
                      </button>

                      <div className="relative shrink-0">
                        <button
                          type="button"
                          aria-label={`Actions for ${doc.title}`}
                          onClick={(e) => {
                            e.stopPropagation();
                            setFolderMenuOpenId(null);
                            setMenuOpenDocId((prev) =>
                              prev === doc.id ? null : doc.id,
                            );
                          }}
                          className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#737373] transition-colors hover:bg-black/5 hover:text-[#111111] dark:text-white/50 dark:hover:bg-white/10 dark:hover:text-white"
                        >
                          <MoreVertical className="h-4 w-4" />
                        </button>

                        {menuOpenDocId === doc.id && (
                          <div
                            onClick={(e) => e.stopPropagation()}
                            className="absolute right-0 top-11 z-40 w-44 rounded-2xl border border-black/10 bg-white py-1 shadow-[0_16px_36px_rgba(0,0,0,0.12)] dark:border-white/12 dark:bg-[#1a1c21] dark:shadow-[0_16px_36px_rgba(0,0,0,0.45)]"
                          >
                            <button
                              type="button"
                              onClick={() => {
                                setMenuOpenDocId(null);
                                setMoveTarget(doc);
                                setInlineFolderName('');
                              }}
                              className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                            >
                              Move to folder
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                setMenuOpenDocId(null);
                                setRenameTarget(doc);
                                setRenameValue(doc.title);
                              }}
                              className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                            >
                              Rename
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                setMenuOpenDocId(null);
                                setTagsTarget(doc);
                                setTagsValue(doc.tags.join(', '));
                              }}
                              className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                            >
                              Tags
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                setMenuOpenDocId(null);
                                setCategoryTarget(doc);
                                setCategoryValue(doc.category ?? '');
                              }}
                              className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                            >
                              Category
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                setMenuOpenDocId(null);
                                setDocNoteTarget(doc);
                                setDocNoteValue(doc.note ?? '');
                              }}
                              className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                            >
                              Note
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                setMenuOpenDocId(null);
                                setDeleteTarget(doc);
                              }}
                              className="flex min-h-[38px] w-full items-center px-3.5 text-left text-xs font-medium text-[#E04726] hover:bg-red-500/10"
                            >
                              Delete
                            </button>
                          </div>
                        )}
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </section>
          </div>
        )}
      </main>

      <input
        ref={fileInputRef}
        type="file"
        multiple
        className="hidden"
        onChange={(e) => {
          handleFilesSelected(e.target.files);
          e.target.value = '';
        }}
      />

      <div className="absolute bottom-5 right-5 z-30">
        <button
          type="button"
          onClick={() => setAddSheetOpen(true)}
          aria-label="Add document or folder"
          className="inline-flex h-12 w-12 items-center justify-center rounded-full bg-[#111111] text-white shadow-lg transition-transform hover:opacity-90 active:scale-95 dark:bg-white dark:text-[#111111]"
        >
          <Plus className="h-5 w-5 stroke-[2.4]" />
        </button>
      </div>

      <BottomSheet open={addSheetOpen} onClose={() => setAddSheetOpen(false)}>
        <div className="divide-y divide-black/8 dark:divide-white/10">
          <button
            type="button"
            onClick={() => {
              setAddSheetOpen(false);
              fileInputRef.current?.click();
            }}
            className="flex min-h-[52px] w-full items-center gap-3.5 px-6 text-left text-sm font-medium text-[#111111] hover:bg-black/[0.03] dark:text-white dark:hover:bg-white/[0.04]"
          >
            <Paperclip className="h-4.5 w-4.5 text-[#E04726]" />
            <span>Add file(s)</span>
          </button>
          <button
            type="button"
            onClick={() => {
              setAddSheetOpen(false);
              setNoteTitle('');
              setNoteBody('');
              setNewNoteOpen(true);
            }}
            className="flex min-h-[52px] w-full items-center gap-3.5 px-6 text-left text-sm font-medium text-[#111111] hover:bg-black/[0.03] dark:text-white dark:hover:bg-white/[0.04]"
          >
            <FilePlus2 className="h-4.5 w-4.5 text-[#E04726]" />
            <span>New note</span>
          </button>
          {!activeFolderId && (
            <button
              type="button"
              onClick={() => {
                setAddSheetOpen(false);
                setNewFolderName('');
                setNewFolderOpen(true);
              }}
              className="flex min-h-[52px] w-full items-center gap-3.5 px-6 text-left text-sm font-medium text-[#111111] hover:bg-black/[0.03] dark:text-white dark:hover:bg-white/[0.04]"
            >
              <FolderPlus className="h-4.5 w-4.5 text-[#E04726]" />
              <span>New folder</span>
            </button>
          )}
        </div>
      </BottomSheet>

      <ModalDialog
        open={newFolderOpen}
        title="New folder"
        onClose={() => setNewFolderOpen(false)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setNewFolderOpen(false)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleCreateFolder}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Create
            </button>
          </>
        }
      >
        <input
          type="text"
          autoFocus
          placeholder="Folder name"
          value={newFolderName}
          onChange={(e) => setNewFolderName(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') handleCreateFolder();
          }}
          className="h-10 w-full rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
        />
      </ModalDialog>

      <ModalDialog
        open={renameFolderTarget !== null}
        title="Rename folder"
        onClose={() => setRenameFolderTarget(null)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setRenameFolderTarget(null)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleSaveRenameFolder}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Save
            </button>
          </>
        }
      >
        <input
          type="text"
          autoFocus
          value={renameFolderValue}
          onChange={(e) => setRenameFolderValue(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') handleSaveRenameFolder();
          }}
          className="h-10 w-full rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-sm text-[#111111] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:focus:border-white"
        />
      </ModalDialog>

      <ModalDialog
        open={deleteFolderTarget !== null}
        title="Delete folder?"
        onClose={() => setDeleteFolderTarget(null)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setDeleteFolderTarget(null)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleConfirmDeleteFolder}
              className="min-h-[38px] rounded-full bg-[#E04726] px-5 text-xs font-semibold text-white hover:opacity-90"
            >
              Delete
            </button>
          </>
        }
      >
        <p>
          &ldquo;{deleteFolderTarget?.name}&rdquo; will be removed. Documents inside
          will be kept as unfiled.
        </p>
      </ModalDialog>

      <ModalDialog
        open={moveTarget !== null}
        title="Move to folder"
        onClose={() => setMoveTarget(null)}
      >
        <div className="space-y-3">
          <div className="max-h-52 divide-y divide-black/8 overflow-y-auto rounded-xl border border-black/8 bg-[#f7f7f7] dark:divide-white/10 dark:border-white/12 dark:bg-[#111215]">
            <button
              type="button"
              onClick={() => handleMoveToFolder(null)}
              className="flex min-h-[42px] w-full items-center justify-between px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
            >
              <span>Unfiled (Root)</span>
              {!moveTarget?.folderId && (
                <Check className="h-4 w-4 text-[#E04726]" />
              )}
            </button>
            {folders.map((folder) => {
              const selected = moveTarget?.folderId === folder.id;
              return (
                <button
                  key={folder.id}
                  type="button"
                  onClick={() => handleMoveToFolder(folder.id)}
                  className="flex min-h-[42px] w-full items-center justify-between px-3.5 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                >
                  <span className="truncate">{folder.name}</span>
                  {selected && <Check className="h-4 w-4 text-[#E04726]" />}
                </button>
              );
            })}
          </div>

          <div className="flex items-center gap-2 pt-1">
            <input
              type="text"
              placeholder="Or create new folder…"
              value={inlineFolderName}
              onChange={(e) => setInlineFolderName(e.target.value)}
              onKeyDown={(e) => {
                if (e.key === 'Enter') handleCreateAndMoveFolder();
              }}
              className="h-9 min-w-0 flex-1 rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-xs text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
            />
            <button
              type="button"
              onClick={handleCreateAndMoveFolder}
              disabled={inlineFolderName.trim().length === 0}
              className="min-h-[36px] shrink-0 rounded-full bg-[#111111] px-4 text-xs font-semibold text-white disabled:opacity-40 dark:bg-white dark:text-[#111111]"
            >
              Create
            </button>
          </div>
        </div>
      </ModalDialog>

      <ModalDialog
        open={newNoteOpen}
        title="New note"
        onClose={() => setNewNoteOpen(false)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setNewNoteOpen(false)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleCreateNote}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Add
            </button>
          </>
        }
      >
        <div className="space-y-3">
          <input
            type="text"
            autoFocus
            placeholder="Title"
            value={noteTitle}
            onChange={(e) => setNoteTitle(e.target.value)}
            className="h-10 w-full rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
          />
          <textarea
            rows={4}
            placeholder="Content"
            value={noteBody}
            onChange={(e) => setNoteBody(e.target.value)}
            className="w-full rounded-xl border border-black/12 bg-[#f7f7f7] p-3 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
          />
        </div>
      </ModalDialog>

      <ModalDialog
        open={renameTarget !== null}
        title="Rename"
        onClose={() => setRenameTarget(null)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setRenameTarget(null)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleSaveRename}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Save
            </button>
          </>
        }
      >
        <input
          type="text"
          autoFocus
          value={renameValue}
          onChange={(e) => setRenameValue(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') handleSaveRename();
          }}
          className="h-10 w-full rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-sm text-[#111111] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:focus:border-white"
        />
      </ModalDialog>

      <ModalDialog
        open={tagsTarget !== null}
        title="Tags"
        onClose={() => setTagsTarget(null)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setTagsTarget(null)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleSaveTags}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Save
            </button>
          </>
        }
      >
        <input
          type="text"
          autoFocus
          value={tagsValue}
          placeholder="comma, separated, tags"
          onChange={(e) => setTagsValue(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') handleSaveTags();
          }}
          className="h-10 w-full rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
        />
      </ModalDialog>

      <ModalDialog
        open={categoryTarget !== null}
        title="Category"
        onClose={() => setCategoryTarget(null)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setCategoryTarget(null)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleSaveCategory}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Save
            </button>
          </>
        }
      >
        <input
          type="text"
          autoFocus
          value={categoryValue}
          placeholder="e.g. Taxes, Medical"
          onChange={(e) => setCategoryValue(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') handleSaveCategory();
          }}
          className="h-10 w-full rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
        />
      </ModalDialog>

      <ModalDialog
        open={docNoteTarget !== null}
        title="Note"
        onClose={() => setDocNoteTarget(null)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setDocNoteTarget(null)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleSaveDocNote}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Save
            </button>
          </>
        }
      >
        <textarea
          rows={4}
          autoFocus
          value={docNoteValue}
          placeholder="Attach a note"
          onChange={(e) => setDocNoteValue(e.target.value)}
          className="w-full rounded-xl border border-black/12 bg-[#f7f7f7] p-3 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
        />
      </ModalDialog>

      <ModalDialog
        open={deleteTarget !== null}
        title="Delete document?"
        onClose={() => setDeleteTarget(null)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setDeleteTarget(null)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleConfirmDelete}
              className="min-h-[38px] rounded-full bg-[#E04726] px-5 text-xs font-semibold text-white hover:opacity-90"
            >
              Delete
            </button>
          </>
        }
      >
        <p>
          &ldquo;{deleteTarget?.title}&rdquo; will be permanently removed.
        </p>
      </ModalDialog>
    </div>
  );
}
