import { useEffect, useMemo, useRef, useState } from 'react';
import {
  ChevronDown,
  ChevronRight,
  File as FileIcon,
  FilePlus2,
  FileText,
  Folder,
  FolderOpen,
  FolderPlus,
  Image as ImageIcon,
  Moon,
  Paperclip,
  Plus,
  RotateCcw,
  Search,
  Settings,
  Sun,
  X,
} from 'lucide-react';
import { BottomSheet } from '../components/ModalDialog';
import { type AppSettings } from '../models/appSettings';
import { type MenuItemModel, iconForName } from '../models/menuItem';
import {
  type DocumentFolder,
  type StoredDocument,
  formatBytes,
  isImageDocument,
  isTextDocument,
} from '../models/storedDocument';
import { APP_VERSION } from '../services/updateService';

interface HomeScreenProps {
  settings: AppSettings;
  loading: boolean;
  docs: StoredDocument[];
  folders: DocumentFolder[];
  totalBytes: number;
  isDark: boolean;
  onToggleTheme: () => void;
  onSelectMenuItem: (item: MenuItemModel) => void;
  onOpenDocument: (doc: StoredDocument) => void;
  onOpenFolder: (folderId: string) => void;
  onQuickAddFile: () => void;
  onQuickAddNote: () => void;
  onQuickNewFolder: () => void;
  onOpenCustomize: () => void;
  onOpenSettings: () => void;
}

interface CardTheme {
  bg: string;
  text: string;
  muted: string;
  accent: string;
  border: string;
}

const CARD_THEMES: Record<string, CardTheme> = {
  documents: {
    bg: '#E3E1DB',
    text: '#141414',
    muted: 'rgba(20, 20, 20, 0.55)',
    accent: '#E04726',
    border: 'rgba(0, 0, 0, 0.06)',
  },
  add: {
    bg: '#DDFB57',
    text: '#141414',
    muted: 'rgba(20, 20, 20, 0.58)',
    accent: '#141414',
    border: 'rgba(0, 0, 0, 0.06)',
  },
  update: {
    bg: '#A9B6EC',
    text: '#141414',
    muted: 'rgba(20, 20, 20, 0.58)',
    accent: '#1E295E',
    border: 'rgba(0, 0, 0, 0.06)',
  },
  customize: {
    bg: '#8DD67E',
    text: '#141414',
    muted: 'rgba(20, 20, 20, 0.58)',
    accent: '#143D1B',
    border: 'rgba(0, 0, 0, 0.06)',
  },
  settings: {
    bg: '#8C8E93',
    text: '#111111',
    muted: 'rgba(17, 17, 17, 0.62)',
    accent: '#111111',
    border: 'rgba(0, 0, 0, 0.08)',
  },
};

const FALLBACK_THEMES: CardTheme[] = [
  {
    bg: '#F23F5C',
    text: '#141414',
    muted: 'rgba(20, 20, 20, 0.6)',
    accent: '#141414',
    border: 'rgba(0, 0, 0, 0.06)',
  },
  {
    bg: '#B672F7',
    text: '#141414',
    muted: 'rgba(20, 20, 20, 0.6)',
    accent: '#141414',
    border: 'rgba(0, 0, 0, 0.06)',
  },
  {
    bg: '#6BB896',
    text: '#141414',
    muted: 'rgba(20, 20, 20, 0.6)',
    accent: '#141414',
    border: 'rgba(0, 0, 0, 0.06)',
  },
];

function getThemeForCard(id: string, index: number): CardTheme {
  return CARD_THEMES[id] ?? FALLBACK_THEMES[index % FALLBACK_THEMES.length];
}

function CardArtwork({ id, accent }: { id: string; accent: string }) {
  switch (id) {
    case 'documents':
      return (
        <svg
          viewBox="0 0 240 100"
          className="h-24 w-full"
          aria-hidden="true"
        >
          <path d="M52,10 A40,40 0 0,0 52,90 Z" fill={accent} />
          <path d="M98,10 A40,40 0 0,0 98,90 Z" fill={accent} />
          <circle cx="152" cy="50" r="40" fill={accent} />
        </svg>
      );
    case 'add':
      return (
        <svg
          viewBox="0 0 240 100"
          className="h-24 w-full"
          aria-hidden="true"
        >
          <line x1="20" y1="26" x2="220" y2="26" stroke={accent} strokeWidth="2" strokeOpacity="0.22" />
          <line x1="20" y1="50" x2="220" y2="50" stroke={accent} strokeWidth="2" strokeOpacity="0.22" />
          <line x1="20" y1="74" x2="220" y2="74" stroke={accent} strokeWidth="2" strokeOpacity="0.22" />
          <circle cx="120" cy="50" r="24" fill={accent} fillOpacity="0.12" />
          <path d="M120 38 V62 M108 50 H132" stroke={accent} strokeWidth="3.5" strokeLinecap="round" />
        </svg>
      );
    case 'update':
      return (
        <svg
          viewBox="0 0 240 100"
          className="h-24 w-full"
          aria-hidden="true"
        >
          <circle cx="90" cy="50" r="34" fill="none" stroke={accent} strokeWidth="2.5" strokeOpacity="0.3" />
          <circle cx="150" cy="50" r="34" fill={accent} fillOpacity="0.16" />
          <circle cx="120" cy="50" r="14" fill={accent} fillOpacity="0.35" />
        </svg>
      );
    case 'customize':
      return (
        <svg
          viewBox="0 0 240 100"
          className="h-24 w-full"
          aria-hidden="true"
        >
          <rect x="44" y="20" width="44" height="24" rx="12" fill={accent} fillOpacity="0.24" />
          <rect x="98" y="20" width="98" height="24" rx="12" fill={accent} fillOpacity="0.14" />
          <rect x="44" y="54" width="98" height="24" rx="12" fill={accent} fillOpacity="0.14" />
          <rect x="152" y="54" width="44" height="24" rx="12" fill={accent} fillOpacity="0.3" />
        </svg>
      );
    default:
      return (
        <svg
          viewBox="0 0 240 100"
          className="h-24 w-full"
          aria-hidden="true"
        >
          <circle cx="84" cy="50" r="28" fill={accent} fillOpacity="0.16" />
          <circle cx="120" cy="50" r="28" fill={accent} fillOpacity="0.24" />
          <circle cx="156" cy="50" r="28" fill={accent} fillOpacity="0.12" />
        </svg>
      );
  }
}

export function HomeScreen({
  settings,
  loading,
  docs,
  folders,
  totalBytes,
  isDark,
  onToggleTheme,
  onSelectMenuItem,
  onOpenDocument,
  onOpenFolder,
  onQuickAddFile,
  onQuickAddNote,
  onQuickNewFolder,
  onOpenCustomize,
  onOpenSettings,
}: HomeScreenProps) {
  const visibleItems = settings.menuItems
    .filter((m) => m.visible)
    .slice()
    .sort((a, b) => a.order - b.order);

  const [step, setStep] = useState(0);
  const [dragging, setDragging] = useState(false);
  const [dragOffsetPx, setDragOffsetPx] = useState(0);
  const [menuOpen, setMenuOpen] = useState(false);
  const [addSheetOpen, setAddSheetOpen] = useState(false);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedTag, setSelectedTag] = useState<string | null>(null);
  const [searchFocused, setSearchFocused] = useState(false);

  const dragStartY = useRef<number | null>(null);
  const wheelLockRef = useRef<number>(0);
  const searchInputRef = useRef<HTMLInputElement | null>(null);

  const count = visibleItems.length;
  const activeIndex = count > 0 ? ((step % count) + count) % count : 0;
  const latestDoc = docs[0] ?? null;

  const folderMap = useMemo(() => {
    const map = new Map<string, DocumentFolder>();
    for (const f of folders) map.set(f.id, f);
    return map;
  }, [folders]);

  const folderDocCounts = useMemo(() => {
    const counts = new Map<string, number>();
    for (const d of docs) {
      if (!d.folderId) continue;
      counts.set(d.folderId, (counts.get(d.folderId) ?? 0) + 1);
    }
    return counts;
  }, [docs]);

  const allTags = useMemo(() => {
    const tagSet = new Set<string>();
    for (const d of docs) {
      for (const t of d.tags) {
        const trimmed = t.trim();
        if (trimmed.length > 0) tagSet.add(trimmed);
      }
    }
    return Array.from(tagSet).sort((a, b) => a.localeCompare(b));
  }, [docs]);

  useEffect(() => {
    if (selectedTag && !allTags.includes(selectedTag)) {
      setSelectedTag(null);
    }
  }, [allTags, selectedTag]);

  const isSearching = searchQuery.trim().length > 0 || selectedTag !== null;

  const filteredFolders = useMemo(() => {
    if (selectedTag !== null) return [];
    const q = searchQuery.trim().toLowerCase();
    if (!q) return [];
    return folders.filter((f) => f.name.toLowerCase().includes(q));
  }, [folders, searchQuery, selectedTag]);

  const filteredDocs = useMemo(() => {
    const rawQuery = searchQuery.trim().toLowerCase();
    const q = rawQuery.startsWith('#') ? rawQuery.slice(1) : rawQuery;
    return docs.filter((doc) => {
      if (
        selectedTag !== null &&
        !doc.tags.some((t) => t.trim() === selectedTag)
      ) {
        return false;
      }
      if (!q) return true;
      const matchesTitle = doc.title.toLowerCase().includes(q);
      const matchesTag = doc.tags.some((t) => t.toLowerCase().includes(q));
      const folderName = doc.folderId
        ? (folderMap.get(doc.folderId)?.name ?? '').toLowerCase()
        : '';
      const matchesFolder = folderName.includes(q);
      return matchesTitle || matchesTag || matchesFolder;
    });
  }, [docs, searchQuery, selectedTag, folderMap]);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      const target = e.target as HTMLElement | null;
      if (
        target &&
        (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA')
      ) {
        if (e.key === 'Escape') {
          setSearchQuery('');
          setSelectedTag(null);
          target.blur();
        }
        return;
      }
      if (isSearching) {
        if (e.key === 'Escape') {
          setSearchQuery('');
          setSelectedTag(null);
        }
        return;
      }
      if (count <= 1) return;
      if (e.key === 'ArrowDown' || e.key === 'ArrowRight') {
        setStep((s) => s + 1);
      } else if (e.key === 'ArrowUp' || e.key === 'ArrowLeft') {
        setStep((s) => s - 1);
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [count, isSearching]);

  const circulateBy = (delta: number) => {
    if (count <= 1) return;
    setStep((s) => s + delta);
  };

  const getCardFooter = (item: MenuItemModel) => {
    switch (item.id) {
      case 'documents':
        return {
          metric: `${docs.length}`,
          unit: docs.length === 1 ? 'doc' : 'docs',
          right:
            folders.length > 0
              ? `${folders.length} ${folders.length === 1 ? 'folder' : 'folders'} · ${formatBytes(totalBytes)}`
              : formatBytes(totalBytes),
        };
      case 'add':
        return {
          metric: 'Import',
          unit: 'offline',
          right: 'File · Note',
        };
      case 'update':
        return {
          metric: `v${APP_VERSION}`,
          unit: '',
          right: settings.updateRepoName,
        };
      case 'customize':
        return {
          metric: `${visibleItems.length}`,
          unit: 'cards',
          right: 'Order · Icons',
        };
      case 'settings':
        return {
          metric: 'Local',
          unit: 'vault',
          right: 'No sync',
        };
      default:
        return {
          metric: 'Vault',
          unit: '',
          right: 'Offline',
        };
    }
  };

  const finishDrag = (clientY: number) => {
    if (dragStartY.current === null) return;
    const delta = clientY - dragStartY.current;
    dragStartY.current = null;
    setDragging(false);
    setDragOffsetPx(0);
    if (delta < -28) circulateBy(1);
    else if (delta > 28) circulateBy(-1);
  };

  return (
    <div
      className="relative flex h-full flex-col justify-between overflow-hidden bg-[#f7f7f7] text-[#111111] transition-colors duration-200 dark:bg-[#111215] dark:text-[#f5f5f7]"
      onClick={() => {
        if (menuOpen) setMenuOpen(false);
      }}
    >
      {/* Editorial Two-Line Header */}
      <header className="relative z-30 flex shrink-0 items-start justify-between px-6 pt-6">
        <h1 className="text-[28px] font-bold leading-[1.06] tracking-[-0.03em] text-[#111111] dark:text-white">
          <span className="block">Keep.Svn</span>
          <span className="block text-[#A3A3A8] dark:text-white/40">
            Your Docs
          </span>
        </h1>

        <div className="relative flex items-center gap-1">
          <button
            type="button"
            onClick={onToggleTheme}
            title={isDark ? 'Switch to light theme' : 'Switch to dark theme'}
            aria-label={
              isDark ? 'Switch to light theme' : 'Switch to dark theme'
            }
            className="flex h-11 w-11 items-center justify-center rounded-full text-[#111111]/70 transition-colors hover:bg-black/5 hover:text-[#111111] dark:text-white/70 dark:hover:bg-white/10 dark:hover:text-white"
          >
            {isDark ? (
              <Sun className="h-4.5 w-4.5" />
            ) : (
              <Moon className="h-4.5 w-4.5" />
            )}
          </button>

          <button
            type="button"
            onClick={(e) => {
              e.stopPropagation();
              setMenuOpen((v) => !v);
            }}
            aria-label="Quick menu"
            aria-expanded={menuOpen}
            className="flex h-11 w-11 items-center justify-center rounded-full text-[#111111]/70 transition-colors hover:bg-black/5 hover:text-[#111111] dark:text-white/70 dark:hover:bg-white/10 dark:hover:text-white"
          >
            <ChevronDown
              className={`h-5 w-5 transition-transform duration-200 ${
                menuOpen ? 'rotate-180' : ''
              }`}
            />
          </button>

          {menuOpen && (
            <div
              onClick={(e) => e.stopPropagation()}
              className="absolute right-0 top-12 z-40 w-48 rounded-2xl border border-black/10 bg-white py-1.5 shadow-[0_16px_40px_rgba(0,0,0,0.12)] dark:border-white/12 dark:bg-[#1a1c21] dark:shadow-[0_16px_40px_rgba(0,0,0,0.5)]"
            >
              {latestDoc && (
                <button
                  type="button"
                  onClick={() => {
                    setMenuOpen(false);
                    onOpenDocument(latestDoc);
                  }}
                  className="flex min-h-[40px] w-full items-center px-4 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                >
                  <span className="truncate">Latest: {latestDoc.title}</span>
                </button>
              )}
              {folders.slice(0, 4).map((folder) => (
                <button
                  key={folder.id}
                  type="button"
                  onClick={() => {
                    setMenuOpen(false);
                    onOpenFolder(folder.id);
                  }}
                  className="flex min-h-[38px] w-full items-center gap-2 px-4 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
                >
                  <Folder className="h-3.5 w-3.5 shrink-0 text-[#737373] dark:text-white/50" />
                  <span className="truncate">{folder.name}</span>
                </button>
              ))}
              <button
                type="button"
                onClick={() => {
                  setMenuOpen(false);
                  onOpenCustomize();
                }}
                className="flex min-h-[40px] w-full items-center px-4 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
              >
                Customize menu
              </button>
              <button
                type="button"
                onClick={() => {
                  setMenuOpen(false);
                  onOpenSettings();
                }}
                className="flex min-h-[40px] w-full items-center px-4 text-left text-xs font-medium text-[#111111] hover:bg-black/[0.04] dark:text-white dark:hover:bg-white/[0.06]"
              >
                Settings
              </button>
            </div>
          )}
        </div>
      </header>

      {/* Global Search Bar */}
      <div className="relative z-20 shrink-0 px-6 pb-1 pt-3">
        <div className="relative">
          <Search className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-[#8a8a8f] dark:text-white/40" />
          <input
            ref={searchInputRef}
            type="text"
            value={searchQuery}
            onFocus={() => setSearchFocused(true)}
            onBlur={() => setSearchFocused(false)}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Search by title or tag"
            aria-label="Search documents by title or content tags"
            className="h-10 w-full rounded-full border border-black/10 bg-white pl-10 pr-9 text-sm text-[#111111] placeholder:text-[#9a9aa0] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#1a1c21] dark:text-white dark:placeholder:text-white/35 dark:focus:border-white"
          />
          {isSearching && (
            <button
              type="button"
              onClick={() => {
                setSearchQuery('');
                setSelectedTag(null);
              }}
              aria-label="Clear search"
              className="absolute right-1.5 top-1/2 flex h-7 w-7 -translate-y-1/2 items-center justify-center rounded-full text-[#737373] hover:bg-black/5 hover:text-[#111111] dark:text-white/55 dark:hover:bg-white/10 dark:hover:text-white"
            >
              <X className="h-3.5 w-3.5" />
            </button>
          )}
        </div>

        {allTags.length > 0 && (searchFocused || isSearching) && (
          <div className="mt-2 flex items-center gap-1.5 overflow-x-auto pb-0.5">
            <button
              type="button"
              onMouseDown={(e) => e.preventDefault()}
              onClick={() => setSelectedTag(null)}
              className={`min-h-[30px] shrink-0 whitespace-nowrap rounded-full px-3 text-xs transition-colors ${
                selectedTag === null
                  ? 'bg-[#111111] font-semibold text-white dark:bg-white dark:text-[#111111]'
                  : 'text-[#666666] hover:bg-black/5 hover:text-[#111111] dark:text-white/60 dark:hover:bg-white/10 dark:hover:text-white'
              }`}
            >
              All tags
            </button>
            {allTags.map((tag) => {
              const active = selectedTag === tag;
              return (
                <button
                  key={tag}
                  type="button"
                  onMouseDown={(e) => e.preventDefault()}
                  onClick={() => setSelectedTag(active ? null : tag)}
                  className={`min-h-[30px] shrink-0 whitespace-nowrap rounded-full px-3 text-xs transition-colors ${
                    active
                      ? 'bg-[#E04726] font-semibold text-white'
                      : 'text-[#666666] hover:bg-black/5 hover:text-[#111111] dark:text-white/60 dark:hover:bg-white/10 dark:hover:text-white'
                  }`}
                >
                  #{tag}
                </button>
              );
            })}
          </div>
        )}
      </div>

      {/* Main Content: Global Search Results OR Vertical Circulating Card Stack */}
      <main
        className={`relative z-10 flex min-h-0 flex-1 ${
          isSearching
            ? 'flex-col overflow-y-auto px-6 pb-2 pt-3'
            : 'items-center justify-center px-4'
        }`}
      >
        {loading ? (
          <div className="m-auto h-6 w-6 animate-spin rounded-full border-2 border-[#111111] border-t-transparent dark:border-white dark:border-t-transparent" />
        ) : isSearching ? (
          <div className="flex flex-1 flex-col">
            <div className="mb-2 flex items-center justify-between text-xs text-[#737373] dark:text-white/50">
              <span className="tabular-nums">
                {filteredFolders.length + filteredDocs.length}{' '}
                {filteredFolders.length + filteredDocs.length === 1
                  ? 'result'
                  : 'results'}
              </span>
              <button
                type="button"
                onClick={() => {
                  setSearchQuery('');
                  setSelectedTag(null);
                }}
                className="font-medium text-[#111111] hover:underline dark:text-white"
              >
                Done
              </button>
            </div>

            {filteredFolders.length === 0 && filteredDocs.length === 0 ? (
              <div className="flex flex-1 flex-col items-center justify-center gap-3 py-10 text-center">
                <p className="text-xs text-[#737373] dark:text-white/50">
                  {docs.length === 0 && folders.length === 0
                    ? 'No documents stored yet.'
                    : 'No folders or documents match your search.'}
                </p>
                <button
                  type="button"
                  onClick={() => {
                    setSearchQuery('');
                    setSelectedTag(null);
                  }}
                  className="min-h-[38px] rounded-full border border-black/12 bg-white px-4 text-xs font-medium text-[#111111] hover:bg-black/[0.03] dark:border-white/12 dark:bg-[#1a1c21] dark:text-white dark:hover:bg-white/10"
                >
                  Back to cards
                </button>
              </div>
            ) : (
              <div className="divide-y divide-black/8 dark:divide-white/10">
                {filteredFolders.map((folder) => {
                  const docCount = folderDocCounts.get(folder.id) ?? 0;
                  return (
                    <button
                      key={`folder-${folder.id}`}
                      type="button"
                      onClick={() => {
                        setSearchQuery('');
                        setSelectedTag(null);
                        onOpenFolder(folder.id);
                      }}
                      className="flex min-h-[60px] w-full items-center gap-3 py-2 text-left transition-colors hover:bg-black/[0.02] dark:hover:bg-white/[0.03]"
                    >
                      <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#E3E1DB] dark:bg-white/10">
                        <Folder className="h-4 w-4 text-[#111111] dark:text-white" />
                      </div>
                      <div className="min-w-0 flex-1">
                        <div className="truncate text-sm font-semibold text-[#111111] dark:text-white">
                          {folder.name}
                        </div>
                        <div className="mt-0.5 truncate text-xs text-[#737373] tabular-nums dark:text-white/50">
                          Folder · {docCount} {docCount === 1 ? 'doc' : 'docs'}
                        </div>
                      </div>
                      <ChevronRight className="h-4 w-4 shrink-0 text-[#9a9aa0] dark:text-white/40" />
                    </button>
                  );
                })}
                {filteredDocs.map((doc) => {
                  const Icon = isImageDocument(doc)
                    ? ImageIcon
                    : isTextDocument(doc)
                      ? FileText
                      : FileIcon;
                  const metaParts = [formatBytes(doc.sizeBytes)];
                  if (doc.folderId) {
                    const fName = folderMap.get(doc.folderId)?.name;
                    if (fName) metaParts.push(fName);
                  }
                  if (doc.tags.length > 0) metaParts.push(doc.tags.join(', '));
                  if (doc.category && doc.category.length > 0) {
                    metaParts.push(doc.category);
                  }
                  return (
                    <button
                      key={doc.id}
                      type="button"
                      onClick={() => onOpenDocument(doc)}
                      className="flex min-h-[60px] w-full items-center gap-3 py-2 text-left transition-colors hover:bg-black/[0.02] dark:hover:bg-white/[0.03]"
                    >
                      <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#EAE9E4] dark:bg-white/10">
                        <Icon
                          className={`h-4 w-4 ${
                            isImageDocument(doc)
                              ? 'text-[#E04726]'
                              : isTextDocument(doc)
                                ? 'text-[#111111] dark:text-white'
                                : 'text-[#737373] dark:text-white/60'
                          }`}
                        />
                      </div>
                      <div className="min-w-0 flex-1">
                        <div className="truncate text-sm font-semibold text-[#111111] dark:text-white">
                          {doc.title}
                        </div>
                        <div className="mt-0.5 truncate text-xs text-[#737373] tabular-nums dark:text-white/50">
                          {metaParts.join(' · ')}
                        </div>
                      </div>
                    </button>
                  );
                })}
              </div>
            )}
          </div>
        ) : count === 0 ? (
          <div className="flex flex-col items-center gap-3 text-center">
            <p className="text-sm text-[#737373] dark:text-white/55">
              No visible cards.
            </p>
            <button
              type="button"
              onClick={onOpenCustomize}
              className="min-h-[44px] rounded-full bg-[#111111] px-6 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Customize menu
            </button>
          </div>
        ) : (
          <div
            className="relative h-[375px] w-full touch-none select-none"
            onPointerDown={(e) => {
              dragStartY.current = e.clientY;
              setDragging(true);
              setDragOffsetPx(0);
            }}
            onPointerMove={(e) => {
              if (dragStartY.current === null) return;
              const delta = e.clientY - dragStartY.current;
              setDragOffsetPx(Math.max(-96, Math.min(96, delta)));
            }}
            onPointerUp={(e) => finishDrag(e.clientY)}
            onPointerLeave={(e) => finishDrag(e.clientY)}
            onPointerCancel={() => {
              dragStartY.current = null;
              setDragging(false);
              setDragOffsetPx(0);
            }}
            onWheel={(e) => {
              const now = Date.now();
              if (now - wheelLockRef.current < 210) return;
              if (Math.abs(e.deltaY) > 14) {
                wheelLockRef.current = now;
                circulateBy(e.deltaY > 0 ? 1 : -1);
              }
            }}
          >
            {visibleItems.map((item, idx) => {
              let signedOffset = idx - activeIndex;
              if (signedOffset > count / 2) signedOffset -= count;
              if (signedOffset < -count / 2) signedOffset += count;

              const continuousOffset = signedOffset + dragOffsetPx / 130;
              const absOffset = Math.abs(continuousOffset);
              const isFront = signedOffset === 0;

              // Layered vertical deck: upper cards fan upward, lower cards cascade beneath
              const translateY =
                continuousOffset === 0
                  ? 0
                  : continuousOffset < 0
                    ? continuousOffset * 27 - 10
                    : continuousOffset * 25 + 8;

              const scale = Math.max(0.74, 1 - absOffset * 0.065);
              const zIndex = 40 - Math.round(absOffset * 10);
              const opacity = absOffset > 2.6 ? 0.85 : 1;

              const theme = getThemeForCard(item.id, idx);
              const Icon = iconForName(item.iconName);
              const footer = getCardFooter(item);

              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => {
                    if (Math.abs(dragOffsetPx) > 8) return;
                    if (isFront) {
                      onSelectMenuItem(item);
                    } else {
                      circulateBy(signedOffset);
                    }
                  }}
                  style={{
                    transform: `translate3d(0px, ${translateY}px, 0px) scale(${scale})`,
                    zIndex,
                    opacity,
                    backgroundColor: theme.bg,
                    color: theme.text,
                    borderColor: theme.border,
                  }}
                  aria-label={
                    isFront ? `Open ${item.label}` : `Circulate to ${item.label}`
                  }
                  className={`smooth-spring absolute left-1/2 top-1/2 -ml-[150px] -mt-[100px] flex h-[200px] w-[300px] flex-col justify-between rounded-[22px] border p-5 text-left shadow-[0_12px_30px_rgba(0,0,0,0.08)] focus-visible:outline-2 focus-visible:outline-[#111111] dark:shadow-[0_16px_38px_rgba(0,0,0,0.45)] dark:focus-visible:outline-white ${
                    dragging ? 'duration-0' : 'transition-all duration-[420ms]'
                  }`}
                >
                  {/* Top Strip (always visible even when stacked above center) */}
                  <div className="flex w-full items-center justify-between gap-2">
                    <span className="truncate text-[14px] font-semibold tracking-tight">
                      {item.label}
                    </span>
                    <Icon className="h-4 w-4 shrink-0 opacity-75" />
                  </div>

                  {/* Swiss Geometric Center Artwork */}
                  <div className="my-auto flex items-center justify-center py-1">
                    <CardArtwork id={item.id} accent={theme.accent} />
                  </div>

                  {/* Bottom Info Strip (always visible when stacked below center) */}
                  <div className="flex w-full items-baseline justify-between gap-3">
                    <div className="flex items-baseline gap-1 tabular-nums">
                      <span className="text-[26px] font-bold leading-none tracking-[-0.03em]">
                        {footer.metric}
                      </span>
                      {footer.unit && (
                        <span
                          className="text-xs font-medium"
                          style={{ color: theme.muted }}
                        >
                          {footer.unit}
                        </span>
                      )}
                    </div>
                    <span
                      className="truncate text-[11px] font-medium tabular-nums"
                      style={{ color: theme.muted }}
                    >
                      {footer.right}
                    </span>
                  </div>
                </button>
              );
            })}
          </div>
        )}
      </main>

      {/* Floating 5-Action Navigation Dock */}
      <footer className="relative z-20 shrink-0 px-4 pb-5 pt-2">
        <nav
          aria-label="Quick dock"
          className="grid grid-cols-5 items-center rounded-[28px] border border-black/8 bg-white/90 px-1.5 py-2 shadow-[0_10px_28px_rgba(0,0,0,0.07)] backdrop-blur-xl dark:border-white/10 dark:bg-[#1a1c21]/90 dark:shadow-[0_12px_32px_rgba(0,0,0,0.45)]"
        >
          <button
            type="button"
            onClick={() => {
              const docsItem = visibleItems.find((i) => i.id === 'documents');
              onSelectMenuItem(
                docsItem ?? {
                  id: 'documents',
                  label: 'Documents',
                  iconName: 'folder',
                  order: 0,
                  visible: true,
                },
              );
            }}
            className="flex min-h-[48px] flex-col items-center justify-center gap-1 rounded-2xl text-[#555555] transition-colors hover:bg-black/[0.04] hover:text-[#111111] dark:text-white/65 dark:hover:bg-white/[0.06] dark:hover:text-white"
          >
            <FolderOpen className="h-4.5 w-4.5" />
            <span className="whitespace-nowrap text-[10px] font-semibold tracking-tight">
              Docs
            </span>
          </button>

          <button
            type="button"
            onClick={() => {
              searchInputRef.current?.focus();
            }}
            className={`flex min-h-[48px] flex-col items-center justify-center gap-1 rounded-2xl transition-colors ${
              isSearching
                ? 'text-[#E04726]'
                : 'text-[#555555] hover:bg-black/[0.04] hover:text-[#111111] dark:text-white/65 dark:hover:bg-white/[0.06] dark:hover:text-white'
            }`}
          >
            <Search className="h-4.5 w-4.5" />
            <span className="whitespace-nowrap text-[10px] font-semibold tracking-tight">
              Search
            </span>
          </button>

          <button
            type="button"
            onClick={() => setAddSheetOpen(true)}
            aria-label="Add document or folder"
            className="flex min-h-[48px] flex-col items-center justify-center gap-1 transition-transform active:scale-95"
          >
            <span className="flex h-10 w-10 items-center justify-center rounded-full bg-[#111111] text-white shadow-sm dark:bg-white dark:text-[#111111]">
              <Plus className="h-4.5 w-4.5 stroke-[2.4]" />
            </span>
            <span className="whitespace-nowrap text-[10px] font-semibold tracking-tight text-[#111111] dark:text-white">
              Add Doc
            </span>
          </button>

          <button
            type="button"
            onClick={() => {
              if (isSearching) {
                setSearchQuery('');
                setSelectedTag(null);
              } else {
                circulateBy(1);
              }
            }}
            disabled={!isSearching && count <= 1}
            className="flex min-h-[48px] flex-col items-center justify-center gap-1 rounded-2xl text-[#555555] transition-colors hover:bg-black/[0.04] hover:text-[#111111] disabled:opacity-40 dark:text-white/65 dark:hover:bg-white/[0.06] dark:hover:text-white"
          >
            <RotateCcw className="h-4.5 w-4.5" />
            <span className="whitespace-nowrap text-[10px] font-semibold tracking-tight">
              {isSearching ? 'Cards' : 'Cycle'}
            </span>
          </button>

          <button
            type="button"
            onClick={onOpenSettings}
            className="flex min-h-[48px] flex-col items-center justify-center gap-1 rounded-2xl text-[#555555] transition-colors hover:bg-black/[0.04] hover:text-[#111111] dark:text-white/65 dark:hover:bg-white/[0.06] dark:hover:text-white"
          >
            <Settings className="h-4.5 w-4.5" />
            <span className="whitespace-nowrap text-[10px] font-semibold tracking-tight">
              Settings
            </span>
          </button>
        </nav>
      </footer>

      <BottomSheet open={addSheetOpen} onClose={() => setAddSheetOpen(false)}>
        <div className="divide-y divide-black/8 dark:divide-white/10">
          <button
            type="button"
            onClick={() => {
              setAddSheetOpen(false);
              onQuickAddFile();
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
              onQuickAddNote();
            }}
            className="flex min-h-[52px] w-full items-center gap-3.5 px-6 text-left text-sm font-medium text-[#111111] hover:bg-black/[0.03] dark:text-white dark:hover:bg-white/[0.04]"
          >
            <FilePlus2 className="h-4.5 w-4.5 text-[#E04726]" />
            <span>New note</span>
          </button>
          <button
            type="button"
            onClick={() => {
              setAddSheetOpen(false);
              onQuickNewFolder();
            }}
            className="flex min-h-[52px] w-full items-center gap-3.5 px-6 text-left text-sm font-medium text-[#111111] hover:bg-black/[0.03] dark:text-white dark:hover:bg-white/[0.04]"
          >
            <FolderPlus className="h-4.5 w-4.5 text-[#E04726]" />
            <span>New folder</span>
          </button>
        </div>
      </BottomSheet>
    </div>
  );
}
