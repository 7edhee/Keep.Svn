import { useState } from 'react';
import {
  AlertCircle,
  ArrowLeft,
  ArrowUpCircle,
  CheckCircle2,
  Download,
  ExternalLink,
  RefreshCw,
  WifiOff,
} from 'lucide-react';
import { type AppSettings } from '../models/appSettings';
import { formatBytes, formatTimestamp } from '../models/storedDocument';
import {
  APP_VERSION,
  UpdateCheckException,
  type UpdateInfo,
  checkForUpdate,
} from '../services/updateService';

interface UpdateScreenProps {
  settings: AppSettings;
  onBack: () => void;
}

export function UpdateScreen({ settings, onBack }: UpdateScreenProps) {
  const [checking, setChecking] = useState(false);
  const [info, setInfo] = useState<UpdateInfo | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [offline, setOffline] = useState(false);

  const repoPath = `${settings.updateRepoOwner}/${settings.updateRepoName}`;

  const handleCheck = async () => {
    setChecking(true);
    setError(null);
    setInfo(null);
    setOffline(false);
    try {
      const result = await checkForUpdate({
        owner: settings.updateRepoOwner,
        repo: settings.updateRepoName,
        currentVersion: APP_VERSION,
      });
      setInfo(result);
    } catch (err) {
      if (err instanceof UpdateCheckException) {
        setError(err.message);
        setOffline(err.offline);
      } else {
        setError(`Unexpected error: ${err instanceof Error ? err.message : String(err)}`);
        setOffline(false);
      }
    } finally {
      setChecking(false);
    }
  };

  return (
    <div className="flex h-full flex-col bg-[#f7f7f7] text-[#111111] transition-colors duration-200 dark:bg-[#111215] dark:text-[#f5f5f7]">
      <header className="flex h-14 shrink-0 items-center gap-1.5 border-b border-black/8 px-3 dark:border-white/10">
        <button
          type="button"
          onClick={onBack}
          aria-label="Back"
          className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#111111]/75 transition-colors hover:bg-black/5 dark:text-white/75 dark:hover:bg-white/10"
        >
          <ArrowLeft className="h-5 w-5" />
        </button>
        <h1 className="truncate text-base font-bold tracking-tight">Update</h1>
      </header>

      <main className="flex-1 space-y-5 overflow-y-auto px-5 py-5">
        <div className="space-y-1">
          <div className="text-xs text-[#737373] dark:text-white/50">
            App version
          </div>
          <div className="text-3xl font-bold tracking-tight tabular-nums text-[#111111] dark:text-white">
            {APP_VERSION}
          </div>
          <div className="break-all text-xs text-[#737373] dark:text-white/50">
            github.com/{repoPath}
          </div>
        </div>

        <p className="text-xs leading-relaxed text-[#737373] dark:text-white/55">
          Your documents are never uploaded. Only this check contacts the internet.
        </p>

        <button
          type="button"
          disabled={checking}
          onClick={handleCheck}
          className="inline-flex min-h-[46px] w-full items-center justify-center gap-2 rounded-full bg-[#111111] px-6 text-xs font-semibold text-white transition-opacity hover:opacity-90 disabled:opacity-50 dark:bg-white dark:text-[#111111]"
        >
          <RefreshCw className={`h-4 w-4 ${checking ? 'animate-spin' : ''}`} />
          <span>{checking ? 'Checking…' : 'Check for updates'}</span>
        </button>

        {error && (
          <div className="border-t border-black/8 pt-4 dark:border-white/10">
            <div className="flex items-start gap-2.5">
              {offline ? (
                <WifiOff className="mt-0.5 h-4 w-4 shrink-0 text-[#E04726]" />
              ) : (
                <AlertCircle className="mt-0.5 h-4 w-4 shrink-0 text-[#E04726]" />
              )}
              <p className="text-xs text-[#E04726]">{error}</p>
            </div>
          </div>
        )}

        {info && (
          <div className="space-y-3 border-t border-black/8 pt-4 dark:border-white/10">
            <div className="flex items-center gap-2">
              {info.updateAvailable ? (
                <ArrowUpCircle className="h-4.5 w-4.5 shrink-0 text-[#E04726]" />
              ) : (
                <CheckCircle2 className="h-4.5 w-4.5 shrink-0 text-[#111111] dark:text-white" />
              )}
              <h2 className="text-sm font-semibold text-[#111111] dark:text-white">
                {info.updateAvailable
                  ? `Update available: ${info.latestVersion}`
                  : 'You are on the latest version'}
              </h2>
            </div>

            <p className="text-xs text-[#737373] tabular-nums dark:text-white/55">
              Current {info.currentVersion} · Latest {info.latestVersion}
            </p>

            {info.publishedAt && (
              <div className="text-[11px] text-[#8a8a8f] tabular-nums dark:text-white/40">
                {formatTimestamp(info.publishedAt)}
              </div>
            )}

            {info.releaseNotes.trim().length > 0 && (
              <pre className="overflow-x-auto whitespace-pre-wrap rounded-2xl border border-black/8 bg-white p-3.5 font-mono text-[11px] leading-relaxed text-[#222222] select-text dark:border-white/10 dark:bg-[#1a1c21] dark:text-white/85">
                {info.releaseNotes}
              </pre>
            )}

            {info.htmlUrl && (
              <a
                href={info.htmlUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex min-h-[38px] items-center gap-2 rounded-full border border-black/12 bg-white px-4 text-xs font-medium text-[#111111] hover:bg-black/[0.03] dark:border-white/12 dark:bg-[#1a1c21] dark:text-white dark:hover:bg-white/10"
              >
                <ExternalLink className="h-3.5 w-3.5" />
                <span>View on GitHub</span>
              </a>
            )}

            {info.assets.length > 0 && (
              <div className="divide-y divide-black/8 pt-2 dark:divide-white/10">
                {info.assets.map((asset) => (
                  <a
                    key={asset.name}
                    href={asset.downloadUrl || undefined}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="flex min-h-[44px] items-center gap-2.5 py-2 text-xs hover:text-[#E04726]"
                  >
                    <Download className="h-3.5 w-3.5 shrink-0 text-[#737373] dark:text-white/50" />
                    <span className="min-w-0 flex-1 truncate text-[#111111] dark:text-white">
                      {asset.name}
                    </span>
                    <span className="text-[11px] text-[#737373] tabular-nums dark:text-white/50">
                      {formatBytes(asset.sizeBytes)}
                    </span>
                  </a>
                ))}
              </div>
            )}
          </div>
        )}
      </main>
    </div>
  );
}
