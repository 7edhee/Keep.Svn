# Offline Docs — Personal Document Vault

An offline-first **React + TypeScript** web application for storing personal documents locally in the browser. Built around a simple promise:

> **Your files stay on your device. No account. No cloud. No analytics.**
> The app works **fully offline** — the only feature that ever touches the
> internet is the optional **Update** check, which reads GitHub Releases.

## Features

- **Store personal documents** — import any file type (PDF, images, text, etc.);
  files are copied into browser-private **IndexedDB** storage (`offline_personal_docs_vault`).
  Add plain-text notes too.
- **Offline-first** — no network is required for anything except checking for
  app updates. No login, no sync, no telemetry.
- **Browse & search** — search across title, original name, tags, category, and
  notes; rename; tag; categorize; attach a note; delete.
- **Inline preview** — images render inline; text/code/JSON/CSV files are shown
  as text; other types show metadata.
- **Customizable menu** — reorder (drag & drop or move controls), show/hide,
  rename, and change the icon of every menu entry; reset to defaults. Persisted
  locally in `localStorage`.
- **Update menu (GitHub Releases)** — checks
  `https://api.github.com/repos/<owner>/<repo>/releases/latest` for a newer
  version than the running app, shows release notes, and links to release assets.
  The GitHub repo (owner + name) is configurable in **Settings**.
- **Light & dark** themes following your system preference.

## Getting started

```bash
npm install
npm run dev
```

## Building & linting

```bash
npm run lint
npm run build
```

## Project structure

```
src/
  App.tsx                        Navigation shell & system theme sync
  main.tsx                       React DOM entry point
  index.css                      Tailwind CSS v4 & typography setup
  components/
    ModalDialog.tsx              Accessible dialog & bottom sheet primitives
  models/
    appSettings.ts               AppSettings model & JSON normalization
    menuItem.ts                  MenuItemModel, default entries, icon map
    storedDocument.ts            StoredDocument model & file type detection
  services/
    documentStore.ts             Offline vault (IndexedDB + in-memory fallback)
    settingsService.ts           LocalStorage persistence for settings
    updateService.ts             GitHub Releases check & semver compare
  screens/
    HomeScreen.tsx               Customizable menu grid
    DocumentsScreen.tsx          Search, import files, notes, metadata actions
    DocumentViewerScreen.tsx     Metadata & inline image/text preview
    MenuCustomizeScreen.tsx      Reorder, rename, show/hide, pick icons, reset
    UpdateScreen.tsx             GitHub Releases version check
    SettingsScreen.tsx           Menu link, GitHub source, storage stats/wipe
```

## License

MIT — see [LICENSE](LICENSE).
