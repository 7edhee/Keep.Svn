export interface DocumentFolder {
  id: string;
  name: string;
  createdAt: string;
  updatedAt: string;
}

export interface StoredDocument {
  id: string;
  title: string;
  storedFileName: string;
  originalName: string;
  mimeType: string | null;
  sizeBytes: number;
  addedAt: string;
  updatedAt: string;
  tags: string[];
  note: string | null;
  category: string | null;
  folderId?: string | null;
}

const IMAGE_EXTENSIONS = new Set([
  'png',
  'jpg',
  'jpeg',
  'gif',
  'webp',
  'bmp',
  'heic',
  'svg',
]);

const TEXT_EXTENSIONS = new Set([
  'txt',
  'md',
  'markdown',
  'json',
  'xml',
  'csv',
  'log',
  'html',
  'htm',
  'css',
  'js',
  'ts',
  'tsx',
  'jsx',
  'dart',
  'yaml',
  'yml',
  'ini',
  'cfg',
  'rtf',
]);

export function getDocumentExtension(originalName: string): string {
  const dot = originalName.lastIndexOf('.');
  if (dot <= 0 || dot === originalName.length - 1) return '';
  return originalName.slice(dot + 1).toLowerCase();
}

export function isImageDocument(doc: StoredDocument): boolean {
  const ext = getDocumentExtension(doc.originalName);
  if (IMAGE_EXTENSIONS.has(ext)) return true;
  return Boolean(doc.mimeType && doc.mimeType.startsWith('image/'));
}

export function isTextDocument(doc: StoredDocument): boolean {
  const ext = getDocumentExtension(doc.originalName);
  if (TEXT_EXTENSIONS.has(ext)) return true;
  return Boolean(doc.mimeType && doc.mimeType.startsWith('text/'));
}

export function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  if (bytes < 1024 * 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  return `${(bytes / (1024 * 1024 * 1024)).toFixed(1)} GB`;
}

export function formatTimestamp(isoString: string): string {
  const d = new Date(isoString);
  if (Number.isNaN(d.getTime())) return isoString;
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
}
