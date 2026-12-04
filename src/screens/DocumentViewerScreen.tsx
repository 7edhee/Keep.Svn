import { useEffect, useState } from 'react';
import { ArrowLeft, Download } from 'lucide-react';
import {
  type StoredDocument,
  formatBytes,
  formatTimestamp,
  getDocumentExtension,
  isImageDocument,
  isTextDocument,
} from '../models/storedDocument';
import { type DocumentStore } from '../services/documentStore';

interface DocumentViewerScreenProps {
  store: DocumentStore;
  doc: StoredDocument;
  folderName?: string | null;
  onBack: () => void;
}

export function DocumentViewerScreen({
  store,
  doc,
  folderName = null,
  onBack,
}: DocumentViewerScreenProps) {
  const [loading, setLoading] = useState(true);
  const [imageUrl, setImageUrl] = useState<string | null>(null);
  const [imageFailed, setImageFailed] = useState(false);
  const [textContent, setTextContent] = useState<string | null>(null);
  const [textError, setTextError] = useState<string | null>(null);

  const isImg = isImageDocument(doc);
  const isTxt = isTextDocument(doc);

  useEffect(() => {
    let cancelled = false;
    let objectUrl: string | null = null;

    async function loadPreview() {
      setLoading(true);
      setImageFailed(false);
      setTextError(null);
      try {
        if (isImg) {
          const bytes = await store.readBytes(doc);
          if (cancelled) return;
          const copy = new Uint8Array(bytes.byteLength);
          copy.set(bytes);
          const blob = new Blob([copy.buffer], {
            type: doc.mimeType ?? 'application/octet-stream',
          });
          objectUrl = URL.createObjectURL(blob);
          setImageUrl(objectUrl);
        } else if (isTxt) {
          const text = await store.readText(doc);
          if (cancelled) return;
          setTextContent(text);
        }
      } catch (err) {
        if (!cancelled) {
          setTextError(err instanceof Error ? err.message : String(err));
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    }

    loadPreview();

    return () => {
      cancelled = true;
      if (objectUrl) URL.revokeObjectURL(objectUrl);
    };
  }, [doc, store, isImg, isTxt]);

  const handleDownload = async () => {
    const bytes = await store.readBytes(doc);
    const copy = new Uint8Array(bytes.byteLength);
    copy.set(bytes);
    const blob = new Blob([copy.buffer], {
      type: doc.mimeType ?? 'application/octet-stream',
    });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = doc.originalName || doc.title;
    a.click();
    window.setTimeout(() => URL.revokeObjectURL(url), 1000);
  };

  const ext = getDocumentExtension(doc.originalName);
  const typeLabel = doc.mimeType ?? (ext.length === 0 ? 'unknown' : ext);

  return (
    <div className="flex h-full flex-col bg-[#f7f7f7] text-[#111111] transition-colors duration-200 dark:bg-[#111215] dark:text-[#f5f5f7]">
      <header className="flex h-14 shrink-0 items-center justify-between gap-2 border-b border-black/8 px-3 dark:border-white/10">
        <div className="flex min-w-0 items-center gap-1.5">
          <button
            type="button"
            onClick={onBack}
            aria-label="Back"
            className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#111111]/75 transition-colors hover:bg-black/5 dark:text-white/75 dark:hover:bg-white/10"
          >
            <ArrowLeft className="h-5 w-5" />
          </button>
          <h1 className="truncate text-base font-bold tracking-tight">
            {doc.title}
          </h1>
        </div>
        <button
          type="button"
          onClick={handleDownload}
          title="Export"
          aria-label="Export file"
          className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full text-[#111111]/75 transition-colors hover:bg-black/5 dark:text-white/75 dark:hover:bg-white/10"
        >
          <Download className="h-4.5 w-4.5" />
        </button>
      </header>

      <main className="flex-1 space-y-5 overflow-y-auto px-4 py-4">
        <dl className="space-y-1.5 border-b border-black/8 pb-4 text-xs dark:border-white/10">
          <MetaRow label="File" value={doc.originalName} />
          <MetaRow label="Type" value={typeLabel} />
          <MetaRow label="Size" value={formatBytes(doc.sizeBytes)} tabular />
          <MetaRow label="Added" value={formatTimestamp(doc.addedAt)} tabular />
          {folderName && <MetaRow label="Folder" value={folderName} />}
          {doc.category && doc.category.length > 0 && (
            <MetaRow label="Category" value={doc.category} />
          )}
          {doc.tags.length > 0 && (
            <MetaRow label="Tags" value={doc.tags.join(', ')} />
          )}
          {doc.note && doc.note.length > 0 && (
            <MetaRow label="Note" value={doc.note} />
          )}
        </dl>

        {loading ? (
          <div className="flex min-h-[160px] items-center justify-center">
            <div className="h-6 w-6 animate-spin rounded-full border-2 border-[#111111] border-t-transparent dark:border-white dark:border-t-transparent" />
          </div>
        ) : isImg && imageUrl && !imageFailed ? (
          <img
            src={imageUrl}
            alt={doc.title}
            referrerPolicy="no-referrer"
            onError={() => setImageFailed(true)}
            className="mx-auto max-h-[60vh] w-auto rounded-2xl object-contain"
          />
        ) : isTxt ? (
          textError ? (
            <p className="text-xs text-[#E04726]">
              Could not read file as text: {textError}
            </p>
          ) : (
            <pre className="overflow-x-auto whitespace-pre-wrap break-words font-mono text-xs leading-relaxed text-[#222222] select-text dark:text-white/85">
              {textContent ?? ''}
            </pre>
          )
        ) : (
          <div className="py-6 text-center">
            <p className="text-xs text-[#666666] dark:text-white/60">
              No inline preview for this file type.
            </p>
            <p className="mt-1 break-all text-[11px] text-[#999999] dark:text-white/40">
              {doc.storedFileName}
            </p>
          </div>
        )}
      </main>
    </div>
  );
}

function MetaRow({
  label,
  value,
  tabular = false,
}: {
  label: string;
  value: string;
  tabular?: boolean;
}) {
  return (
    <div className="flex items-start gap-2.5">
      <dt className="w-20 shrink-0 text-[#737373] dark:text-white/45">
        {label}
      </dt>
      <dd
        className={`min-w-0 flex-1 break-words text-[#111111] dark:text-white/90 ${
          tabular ? 'tabular-nums' : ''
        }`}
      >
        {value}
      </dd>
    </div>
  );
}
