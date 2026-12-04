import { useCallback, useEffect, useState } from 'react';
import {
  type AppSettings,
  type ThemeMode,
  defaultAppSettings,
} from './models/appSettings';
import { type MenuItemModel } from './models/menuItem';
import {
  type DocumentFolder,
  type StoredDocument,
} from './models/storedDocument';
import { DocumentViewerScreen } from './screens/DocumentViewerScreen';
import { DocumentsScreen } from './screens/DocumentsScreen';
import { HomeScreen } from './screens/HomeScreen';
import { MenuCustomizeScreen } from './screens/MenuCustomizeScreen';
import { SettingsScreen } from './screens/SettingsScreen';
import { UpdateScreen } from './screens/UpdateScreen';
import { documentStore } from './services/documentStore';
import { settingsService } from './services/settingsService';

type RouteState =
  | { screen: 'home' }
  | {
      screen: 'documents';
      autoAddMode?: 'sheet' | 'file' | 'note' | 'folder';
      initialFolderId?: string | null;
    }
  | { screen: 'viewer'; doc: StoredDocument }
  | { screen: 'customize'; returnTo: 'home' | 'settings' }
  | { screen: 'update' }
  | { screen: 'settings' };

export function App() {
  const [route, setRoute] = useState<RouteState>({ screen: 'home' });
  const [settings, setSettings] = useState<AppSettings>(defaultAppSettings);
  const [loading, setLoading] = useState(true);
  const [docs, setDocs] = useState<StoredDocument[]>([]);
  const [folders, setFolders] = useState<DocumentFolder[]>([]);
  const [totalBytes, setTotalBytes] = useState(0);
  const [toast, setToast] = useState<string | null>(null);
  const [isDark, setIsDark] = useState(false);

  const refreshStats = useCallback(async () => {
    const [loadedSettings, loadedDocs, loadedFolders, bytes] =
      await Promise.all([
        settingsService.load(),
        documentStore.list(),
        documentStore.listFolders(),
        documentStore.totalBytes(),
      ]);
    setSettings(loadedSettings);
    setDocs(loadedDocs);
    setFolders(loadedFolders);
    setTotalBytes(bytes);
    setLoading(false);
  }, []);

  useEffect(() => {
    refreshStats();
  }, [refreshStats]);

  useEffect(() => {
    const mq = window.matchMedia('(prefers-color-scheme: dark)');
    const apply = () => {
      const darkActive =
        settings.theme === 'dark' ||
        (settings.theme === 'system' && mq.matches);
      document.documentElement.classList.toggle('dark', darkActive);
      setIsDark(darkActive);
    };
    apply();
    const handler = () => {
      if (settings.theme === 'system') apply();
    };
    mq.addEventListener('change', handler);
    return () => mq.removeEventListener('change', handler);
  }, [settings.theme]);

  const handleSetTheme = useCallback(async (theme: ThemeMode) => {
    setSettings((prev) => {
      const next = { ...prev, theme };
      void settingsService.save(next);
      return next;
    });
  }, []);

  const handleToggleTheme = useCallback(() => {
    const nextTheme: ThemeMode = isDark ? 'light' : 'dark';
    void handleSetTheme(nextTheme);
  }, [isDark, handleSetTheme]);

  const notify = useCallback((message: string) => {
    setToast(message);
  }, []);

  useEffect(() => {
    if (!toast) return;
    const timer = window.setTimeout(() => setToast(null), 2800);
    return () => window.clearTimeout(timer);
  }, [toast]);

  const goHome = useCallback(async () => {
    setRoute({ screen: 'home' });
    await refreshStats();
  }, [refreshStats]);

  const handleSelectMenuItem = (item: MenuItemModel) => {
    switch (item.id) {
      case 'documents':
        setRoute({ screen: 'documents' });
        break;
      case 'add':
        setRoute({ screen: 'documents', autoAddMode: 'sheet' });
        break;
      case 'update':
        setRoute({ screen: 'update' });
        break;
      case 'customize':
        setRoute({ screen: 'customize', returnTo: 'home' });
        break;
      case 'settings':
        setRoute({ screen: 'settings' });
        break;
      default:
        break;
    }
  };

  const viewerFolderName =
    route.screen === 'viewer' && route.doc.folderId
      ? folders.find((f) => f.id === route.doc.folderId)?.name ?? null
      : null;

  return (
    <div className="flex min-h-dvh w-full items-center justify-center bg-[#ececec] transition-colors duration-200 dark:bg-[#090a0c] sm:p-4">
      <div className="relative flex h-dvh w-full flex-col overflow-hidden bg-[#f7f7f7] text-[#111111] transition-colors duration-200 dark:bg-[#111215] dark:text-[#f5f5f7] sm:h-[min(860px,calc(100dvh-2rem))] sm:max-w-[412px] sm:rounded-[38px] sm:border sm:border-black/10 sm:shadow-[0_24px_70px_rgba(0,0,0,0.12)] dark:sm:border-white/10 dark:sm:shadow-[0_24px_70px_rgba(0,0,0,0.65)]">
        {route.screen === 'home' && (
          <HomeScreen
            settings={settings}
            loading={loading}
            docs={docs}
            folders={folders}
            totalBytes={totalBytes}
            isDark={isDark}
            onToggleTheme={handleToggleTheme}
            onSelectMenuItem={handleSelectMenuItem}
            onOpenDocument={(doc) => setRoute({ screen: 'viewer', doc })}
            onOpenFolder={(folderId) =>
              setRoute({ screen: 'documents', initialFolderId: folderId })
            }
            onQuickAddFile={() =>
              setRoute({ screen: 'documents', autoAddMode: 'file' })
            }
            onQuickAddNote={() =>
              setRoute({ screen: 'documents', autoAddMode: 'note' })
            }
            onQuickNewFolder={() =>
              setRoute({ screen: 'documents', autoAddMode: 'folder' })
            }
            onOpenCustomize={() =>
              setRoute({ screen: 'customize', returnTo: 'home' })
            }
            onOpenSettings={() => setRoute({ screen: 'settings' })}
          />
        )}

        {route.screen === 'documents' && (
          <DocumentsScreen
            store={documentStore}
            autoAddMode={route.autoAddMode}
            initialFolderId={route.initialFolderId}
            onBack={goHome}
            onOpenDocument={(doc) => setRoute({ screen: 'viewer', doc })}
            onVaultChanged={refreshStats}
            onNotify={notify}
          />
        )}

        {route.screen === 'viewer' && (
          <DocumentViewerScreen
            store={documentStore}
            doc={route.doc}
            folderName={viewerFolderName}
            onBack={() =>
              setRoute({
                screen: 'documents',
                initialFolderId: route.doc.folderId ?? null,
              })
            }
          />
        )}

        {route.screen === 'customize' && (
          <MenuCustomizeScreen
            onBack={async () => {
              await refreshStats();
              if (route.returnTo === 'settings') {
                setRoute({ screen: 'settings' });
              } else {
                setRoute({ screen: 'home' });
              }
            }}
            onSaved={refreshStats}
            onNotify={notify}
          />
        )}

        {route.screen === 'update' && (
          <UpdateScreen settings={settings} onBack={goHome} />
        )}

        {route.screen === 'settings' && (
          <SettingsScreen
            store={documentStore}
            onBack={goHome}
            onOpenCustomize={() =>
              setRoute({ screen: 'customize', returnTo: 'settings' })
            }
            onVaultChanged={refreshStats}
            onThemeChange={handleSetTheme}
            onNotify={notify}
          />
        )}

        {toast && (
          <div
            role="status"
            aria-live="polite"
            className="absolute bottom-6 left-1/2 z-50 -translate-x-1/2 whitespace-nowrap rounded-full bg-[#111111] px-5 py-2 text-xs font-medium text-white shadow-xl dark:bg-white dark:text-[#111111]"
          >
            {toast}
          </div>
        )}
      </div>
    </div>
  );
}
export default App;
