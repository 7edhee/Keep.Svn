import { useEffect, useState } from 'react';
import {
  ArrowDown,
  ArrowLeft,
  ArrowUp,
  Check,
  Eye,
  EyeOff,
  Pencil,
  RotateCcw,
} from 'lucide-react';
import { ModalDialog } from '../components/ModalDialog';
import {
  type MenuItemModel,
  defaultMenuItems,
  iconForName,
  kMenuIconLabels,
  kMenuIcons,
} from '../models/menuItem';
import { settingsService } from '../services/settingsService';

interface MenuCustomizeScreenProps {
  onBack: () => void;
  onSaved?: () => void;
  onNotify: (msg: string) => void;
}

export function MenuCustomizeScreen({
  onBack,
  onSaved,
  onNotify,
}: MenuCustomizeScreenProps) {
  const [items, setItems] = useState<MenuItemModel[]>([]);
  const [loading, setLoading] = useState(true);
  const [dirty, setDirty] = useState(false);

  const [dragIndex, setDragIndex] = useState<number | null>(null);
  const [renameTarget, setRenameTarget] = useState<MenuItemModel | null>(null);
  const [renameValue, setRenameValue] = useState('');
  const [iconTarget, setIconTarget] = useState<MenuItemModel | null>(null);
  const [resetConfirmOpen, setResetConfirmOpen] = useState(false);

  useEffect(() => {
    let active = true;
    settingsService.load().then((settings) => {
      if (!active) return;
      const cloned = settings.menuItems
        .map((m) => ({ ...m }))
        .sort((a, b) => a.order - b.order);
      setItems(cloned);
      setLoading(false);
    });
    return () => {
      active = false;
    };
  }, []);

  const reindex = (list: MenuItemModel[]) =>
    list.map((m, idx) => ({ ...m, order: idx }));

  const moveItem = (from: number, to: number) => {
    if (to < 0 || to >= items.length || from === to) return;
    setItems((prev) => {
      const next = prev.slice();
      const [moved] = next.splice(from, 1);
      next.splice(to, 0, moved);
      return reindex(next);
    });
    setDirty(true);
  };

  const handleSave = async () => {
    const normalized = reindex(items);
    const settings = await settingsService.load();
    await settingsService.save({
      ...settings,
      menuItems: normalized.map((m) => ({ ...m })),
    });
    setItems(normalized);
    setDirty(false);
    onSaved?.();
    onNotify('Menu saved');
  };

  const handleConfirmRename = () => {
    if (!renameTarget) return;
    const label = renameValue.trim();
    if (label.length > 0) {
      setItems((prev) =>
        prev.map((m) => (m.id === renameTarget.id ? { ...m, label } : m)),
      );
      setDirty(true);
    }
    setRenameTarget(null);
  };

  const handlePickIcon = (iconName: string) => {
    if (!iconTarget) return;
    setItems((prev) =>
      prev.map((m) => (m.id === iconTarget.id ? { ...m, iconName } : m)),
    );
    setDirty(true);
    setIconTarget(null);
  };

  const handleToggleVisible = (id: string) => {
    setItems((prev) =>
      prev.map((m) => (m.id === id ? { ...m, visible: !m.visible } : m)),
    );
    setDirty(true);
  };

  const handleConfirmReset = () => {
    setItems(defaultMenuItems());
    setDirty(true);
    setResetConfirmOpen(false);
  };

  return (
    <div className="relative flex h-full flex-col bg-[#f7f7f7] text-[#111111] transition-colors duration-200 dark:bg-[#111215] dark:text-[#f5f5f7]">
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
            Customize menu
          </h1>
        </div>
        <div className="flex shrink-0 items-center gap-1">
          <button
            type="button"
            onClick={() => setResetConfirmOpen(true)}
            title="Reset"
            aria-label="Reset to defaults"
            className="flex h-10 w-10 items-center justify-center rounded-full text-[#737373] hover:bg-black/5 hover:text-[#111111] dark:text-white/55 dark:hover:bg-white/10 dark:hover:text-white"
          >
            <RotateCcw className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={handleSave}
            title="Save"
            aria-label="Save"
            className={`flex h-10 w-10 items-center justify-center rounded-full transition-colors hover:bg-black/5 dark:hover:bg-white/10 ${
              dirty
                ? 'text-[#E04726]'
                : 'text-[#737373] dark:text-white/55'
            }`}
          >
            <Check className="h-5 w-5" />
          </button>
        </div>
      </header>

      <main className="flex-1 overflow-y-auto px-4 py-4">
        {loading ? (
          <div className="flex min-h-[220px] items-center justify-center">
            <div className="h-6 w-6 animate-spin rounded-full border-2 border-[#111111] border-t-transparent dark:border-white dark:border-t-transparent" />
          </div>
        ) : (
          <div className="divide-y divide-black/8 dark:divide-white/10">
            {items.map((item, index) => {
              const Icon = iconForName(item.iconName);
              return (
                <div
                  key={item.id}
                  draggable
                  onDragStart={() => setDragIndex(index)}
                  onDragOver={(e) => e.preventDefault()}
                  onDrop={(e) => {
                    e.preventDefault();
                    if (dragIndex !== null && dragIndex !== index) {
                      moveItem(dragIndex, index);
                    }
                    setDragIndex(null);
                  }}
                  onDragEnd={() => setDragIndex(null)}
                  className={`flex min-h-[60px] items-center gap-2 py-2 ${
                    dragIndex === index ? 'opacity-40' : ''
                  }`}
                >
                  <button
                    type="button"
                    onClick={() => setIconTarget(item)}
                    aria-label={`Change icon for ${item.label}`}
                    className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#EAE9E4] dark:bg-white/10 ${
                      item.visible
                        ? 'text-[#111111] dark:text-white'
                        : 'text-[#999999] dark:text-white/30'
                    }`}
                  >
                    <Icon className="h-4 w-4" />
                  </button>

                  <button
                    type="button"
                    onClick={() => {
                      setRenameTarget(item);
                      setRenameValue(item.label);
                    }}
                    className="min-w-0 flex-1 px-1 text-left"
                  >
                    <div
                      className={`truncate text-sm font-semibold ${
                        item.visible
                          ? 'text-[#111111] dark:text-white'
                          : 'text-[#999999] line-through dark:text-white/30'
                      }`}
                    >
                      {item.label}
                    </div>
                  </button>

                  <div className="flex shrink-0 items-center">
                    <button
                      type="button"
                      onClick={() => moveItem(index, index - 1)}
                      disabled={index === 0}
                      aria-label={`Move ${item.label} up`}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-[#737373] hover:bg-black/5 disabled:opacity-25 dark:text-white/55 dark:hover:bg-white/10"
                    >
                      <ArrowUp className="h-3.5 w-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => moveItem(index, index + 1)}
                      disabled={index === items.length - 1}
                      aria-label={`Move ${item.label} down`}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-[#737373] hover:bg-black/5 disabled:opacity-25 dark:text-white/55 dark:hover:bg-white/10"
                    >
                      <ArrowDown className="h-3.5 w-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => {
                        setRenameTarget(item);
                        setRenameValue(item.label);
                      }}
                      aria-label={`Rename ${item.label}`}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-[#737373] hover:bg-black/5 dark:text-white/55 dark:hover:bg-white/10"
                    >
                      <Pencil className="h-3.5 w-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => handleToggleVisible(item.id)}
                      aria-label={item.visible ? `Hide ${item.label}` : `Show ${item.label}`}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-[#737373] hover:bg-black/5 dark:text-white/55 dark:hover:bg-white/10"
                    >
                      {item.visible ? (
                        <Eye className="h-4 w-4 text-[#111111] dark:text-white" />
                      ) : (
                        <EyeOff className="h-4 w-4 text-[#999999] dark:text-white/30" />
                      )}
                    </button>
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </main>

      <ModalDialog
        open={renameTarget !== null}
        title="Rename menu item"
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
              onClick={handleConfirmRename}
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
            if (e.key === 'Enter') handleConfirmRename();
          }}
          className="h-10 w-full rounded-xl border border-black/12 bg-[#f7f7f7] px-3 text-sm text-[#111111] focus:border-[#111111] focus:outline-none dark:border-white/12 dark:bg-[#111215] dark:text-white dark:focus:border-white"
        />
      </ModalDialog>

      <ModalDialog
        open={iconTarget !== null}
        title="Choose icon"
        onClose={() => setIconTarget(null)}
      >
        <div className="grid grid-cols-4 gap-2">
          {Object.entries(kMenuIcons).map(([name, Icon]) => {
            const active = iconTarget?.iconName === name;
            return (
              <button
                key={name}
                type="button"
                onClick={() => handlePickIcon(name)}
                title={kMenuIconLabels[name] ?? name}
                aria-label={kMenuIconLabels[name] ?? name}
                className={`flex min-h-[44px] items-center justify-center rounded-xl transition-colors ${
                  active
                    ? 'bg-[#111111] text-white dark:bg-white dark:text-[#111111]'
                    : 'bg-[#EAE9E4] text-[#111111] hover:bg-[#dedcd6] dark:bg-white/10 dark:text-white dark:hover:bg-white/15'
                }`}
              >
                <Icon className="h-4.5 w-4.5" />
              </button>
            );
          })}
        </div>
      </ModalDialog>

      <ModalDialog
        open={resetConfirmOpen}
        title="Reset menu?"
        onClose={() => setResetConfirmOpen(false)}
        actions={
          <>
            <button
              type="button"
              onClick={() => setResetConfirmOpen(false)}
              className="min-h-[38px] rounded-full px-4 text-xs font-medium text-[#666666] hover:bg-black/5 dark:text-white/70 dark:hover:bg-white/10"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleConfirmReset}
              className="min-h-[38px] rounded-full bg-[#111111] px-5 text-xs font-semibold text-white dark:bg-white dark:text-[#111111]"
            >
              Reset
            </button>
          </>
        }
      >
        <p>Restore the default menu layout.</p>
      </ModalDialog>
    </div>
  );
}
