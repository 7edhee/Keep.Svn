import { useCallback, useEffect, useState } from 'react';
import { ArrowLeft, SlidersHorizontal, Trash2 } from 'lucide-react';
import { ModalDialog } from '../components/ModalDialog';
import { defaultAppSettings } from '../models/appSettings';
import { formatBytes } from '../models/storedDocument';
import { type DocumentStore } from '../services/documentStore';
import { settingsService } from '../services/settingsService';
import { APP_BUILD, APP_VERSION } from '../services/updateService';

interface SettingsScreenProps {
  store: DocumentStore;
  onBack: () => void;
  onOpenCustomize: () => void;
  onVaultChanged: () => void;
  onNotify: (msg: string) => void;
}

export function SettingsScreen({
  store,
  onBack,
  onOpenCustomize,
  onVaultChanged,
  onNotify,
}: SettingsScreenProps) {
  const [loading, setLoading] = useState(true);
  const [owner, setOwner] = useState('');
  const [repo, setRepo] = useState('');
  const [docCount, setDocCount] = useState(0);
  const [totalBytes, setTotalBytes] = useState(0);
  const [confirmClearOpen, setConfirmClearOpen] = useState(false);

  const load = useCallback(async () => {
    const [settings, docs, total] = await Promise.all([
      settingsService.load(),
      store.list(),
      store.totalBytes(),
    ]);
    setOwner(settings.updateRepoOwner);
    setRepo(settings.updateRepoName);
    setDocCount(docs.length);
    setTotalBytes(total);
    setLoading(false);
  }, [store]);

  useEffect(() => {
    load();
  }, [load]);

  const handleSaveUpdateSource = async () => {
    const current = await settingsService.load();
    await settingsService.save({
      ...current,
      updateRepoOwner: owner.trim() || defaultAppSettings().updateRepoOwner,
      updateRepoName: repo.trim() || defaultAppSettings().updateRepoName,
    });
    onVaultChanged();
    onNotify('Update source saved');
  };

  const handleClearDocuments = async () => {
    await store.clear();
    setConfirmClearOpen(false);
    await load();
    onVaultChanged();
  };

  return (
    <div className="relative flex h-full flex-col bg-[#f7f7f7] text-[#111111]">
      <header className="flex h-14 shrink-0 items-center gap-1.5 border-b border-black/8 px-3">
        <button
          type="button"
          onClick={onBack}
          aria-label="Back"
          className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#111111]/75 transition-colors hover:bg-black/5"
        >
          <ArrowLeft className="h-5 w-5" />
        </button>
        <h1 className="truncate text-base font-bold tracking-tight">Settings</h1>
      </header>

      <main className="flex-1 overflow-y-auto px-5 py-5">
        {loading ? (
          <div className="flex min-h-[220px] items-center justify-center">
            <div className="h-6 w-6 animate-spin rounded-full border-2 border-[#111111] border-t-transparent" />
          </div>
        ) : (
          <div className="space-y-6">
            <section>
              <button
                type="button"
                onClick={onOpenCustomize}
                className="flex min-h-[48px] w-full items-center justify-between gap-3 text-left"
              >
                <div className="flex items-center gap-3">
                  <SlidersHorizontal className="h-4.5 w-4.5 text-[#111111]" />
                  <div>
                    <div className="text-sm font-semibold text-[#111111]">
                      Customize menu
                    </div>
                    <div className="text-xs text-[#737373]">
                      Order, labels, icons, visibility
                    </div>
                  </div>
                </div>
              </button>
            </section>

            <section className="space-y-3 border-t border-black/8 pt-5">
              <div className="text-xs font-medium text-[#737373]">
                GitHub update source
              </div>
              <input
                aria-label="Repository owner"
                type="text"
                value={owner}
                placeholder="Repository owner"
                onChange={(e) => setOwner(e.target.value)}
                className="h-10 w-full rounded-xl border border-black/10 bg-white px-3 text-sm text-[#111111] focus:border-[#111111] focus:outline-none"
              />
              <input
                aria-label="Repository name"
                type="text"
                value={repo}
                placeholder="Repository name"
                onChange={(e) => setRepo(e.target.value)}
                className="h-10 w-full rounded-xl border border-black/10 bg-white px-3 text-sm text-[#111111] focus:border-[#111111] focus:outline-none"
              />
              <div className="flex justify-end">
                <button
                  type="button"
                  onClick={handleSaveUpdateSource}
                  className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white transition-opacity hover:opacity-90"
                >
                  Save
                </button>
              </div>
            </section>

            <section className="space-y-3 border-t border-black/8 pt-5">
              <div className="flex items-center justify-between text-xs">
                <span className="text-[#737373]">Stored documents</span>
                <span className="font-medium text-[#111111] tabular-nums">
                  {docCount} · {formatBytes(totalBytes)}
                </span>
              </div>
              <button
                type="button"
                onClick={() => setConfirmClearOpen(true)}
                className="flex min-h-[44px] items-center gap-2 text-xs font-semibold text-[#E04726] hover:opacity-80"
              >
                <Trash2 className="h-4 w-4" />
                <span>Delete all documents</span>
              </button>
            </section>

            <section className="border-t border-black/8 pt-5 text-xs leading-relaxed text-[#737373]">
              Offline Docs {APP_VERSION}+{APP_BUILD} · No accounts, no cloud sync.
            </section>
          </div>
        )}
      </main>

      <ModalDialog
        open={confirmClearOpen}
        title="Delete all documents?"
        onClose={() => setConfirmClearOpen(false)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setConfirmClearOpen(false)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleClearDocuments}
              className="min-h-[38px] rounded-full bg-[#E04726] px-5 text-xs font-semibold text-white hover:opacity-90"
            >
              Delete all
            </button>
          </>
        }
      >
        <p>
          This permanently removes every stored document from this device.
        </p>
      </ModalDialog>
    </div>
  );
}
