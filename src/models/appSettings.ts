import {
  type MenuItemModel,
  defaultMenuItems,
  menuItemFromJson,
} from './menuItem';

export type ThemeMode = 'light' | 'dark' | 'system';

export interface AppSettings {
  menuItems: MenuItemModel[];
  updateRepoOwner: string;
  updateRepoName: string;
  theme: ThemeMode;
}

export function defaultAppSettings(): AppSettings {
  return {
    menuItems: defaultMenuItems(),
    updateRepoOwner: '7edhee',
    updateRepoName: 'offline-personal-docs',
    theme: 'light',
  };
}

function parseThemeMode(value: unknown): ThemeMode {
  if (value === 'light' || value === 'dark' || value === 'system') {
    return value;
  }
  return 'light';
}

export function appSettingsFromJson(json: Record<string, unknown>): AppSettings {
  const rawItems = Array.isArray(json.menuItems) ? json.menuItems : [];
  const items: MenuItemModel[] = rawItems
    .filter((entry): entry is Record<string, unknown> => typeof entry === 'object' && entry !== null)
    .map(menuItemFromJson)
    .filter((item) => item.id.length > 0);

  // Merge in any defaults introduced in newer app versions.
  const known = new Set(items.map((m) => m.id));
  for (const d of defaultMenuItems()) {
    if (!known.has(d.id)) {
      items.push({ ...d, order: items.length });
    }
  }

  items.sort((a, b) => a.order - b.order);
  for (let i = 0; i < items.length; i++) {
    items[i].order = i;
  }

  const defaults = defaultAppSettings();
  return {
    menuItems: items.length === 0 ? defaults.menuItems : items,
    updateRepoOwner:
      typeof json.updateRepoOwner === 'string'
        ? json.updateRepoOwner
        : defaults.updateRepoOwner,
    updateRepoName:
      typeof json.updateRepoName === 'string'
        ? json.updateRepoName
        : defaults.updateRepoName,
    theme: parseThemeMode(json.theme),
  };
}
