import {
  type AppSettings,
  appSettingsFromJson,
  defaultAppSettings,
} from '../models/appSettings';

const STORAGE_KEY = 'offline_personal_docs_settings_v1';

export class SettingsService {
  async load(): Promise<AppSettings> {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (!raw || raw.trim().length === 0) {
        return defaultAppSettings();
      }
      const parsed: unknown = JSON.parse(raw);
      if (typeof parsed === 'object' && parsed !== null && !Array.isArray(parsed)) {
        return appSettingsFromJson(parsed as Record<string, unknown>);
      }
      return defaultAppSettings();
    } catch {
      return defaultAppSettings();
    }
  }

  async save(settings: AppSettings): Promise<void> {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(settings));
  }
}

export const settingsService = new SettingsService();
