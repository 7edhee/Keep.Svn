<p align="center">
  <img src="assets/banner.png" alt="Keep.Svn banner" width="600">
</p>

# Keep.Svn — Personal Document Vault

<img src="assets/logo.png" alt="Keep.Svn logo" width="96" align="right">

An offline-first **React + TypeScript** web app for storing personal documents locally in your browser.

> **Your files stay on your device. No account. No cloud. No analytics.**
> The app works fully offline. The only feature that ever touches the internet is the optional **Update** check, which reads GitHub Releases.

## Features

- **Store documents:** import any file type (PDF, images, text, etc.). Files are copied into browser-private IndexedDB storage (`keep_svn_vault`). You can also add plain-text notes.
- **Offline-first:** no login, no sync, no telemetry. Nothing needs the network except the update check.
- **Browse and search:** search by title, original filename, tags, category and notes. Rename, tag, categorize, attach a note, or delete.
- **Inline preview:** images render inline, text/code/JSON/CSV files show as text, and other types show metadata.
- **Customizable menu:** reorder (drag and drop or move controls), show/hide, rename, and change the icon of every menu entry. Reset to defaults any time. Saved in `localStorage`.
- **Update menu:** checks `https://api.github.com/repos/<owner>/<repo>/releases/latest` for a newer version, shows release notes, and links to release assets. The GitHub owner and repo name are configurable in **Settings**.
- **Light and dark themes:** follows your system preference.

## Tech stack

- React + TypeScript
- Vite
- Tailwind CSS v4
- IndexedDB (documents) and localStorage (settings)

## Getting started

Requires [Node.js](https://nodejs.org/) and npm.

```bash
git clone https://github.com/7edhee/Keep.Svn.git
cd Keep.Svn
npm install
npm run dev
```

Then open the local URL that Vite prints in the terminal.

## Scripts

| Command | What it does |
| --- | --- |
| `npm run dev` | Start the development server |
| `npm run lint` | Run the linter |
| `npm run build` | Create a production build |

## Project structure

```
src/
  App.tsx                        Navigation shell and system theme sync
  main.tsx                       React DOM entry point
  index.css                      Tailwind CSS v4 and typography setup
  components/
    ModalDialog.tsx              Accessible dialog and bottom sheet primitives
  models/
    appSettings.ts               AppSettings model and JSON normalization
    menuItem.ts                  MenuItemModel, default entries, icon map
    storedDocument.ts            StoredDocument model and file type detection
  services/
    documentStore.ts             Offline vault (IndexedDB with in-memory fallback)
    settingsService.ts           localStorage persistence for settings
    updateService.ts             GitHub Releases check and semver compare
  screens/
    HomeScreen.tsx               Customizable menu grid
    DocumentsScreen.tsx          Search, import files, notes, metadata actions
    DocumentViewerScreen.tsx     Metadata and inline image/text preview
    MenuCustomizeScreen.tsx      Reorder, rename, show/hide, pick icons, reset
    UpdateScreen.tsx             GitHub Releases version check
    SettingsScreen.tsx           Menu link, GitHub source, storage stats/wipe
```

## Privacy and data storage

- Documents and settings are stored only in your browser, on your device.
- The only network request the app makes is the optional update check to the GitHub API.
- Data is tied to the browser profile and site origin. A different browser, profile or URL will not see your vault.

## Limitations

- **Browser storage can be cleared.** Clearing site data, or the browser reclaiming space under storage pressure, can permanently delete your documents. Keep separate copies of anything important.
- **Not encrypted.** Files are stored as-is in IndexedDB, so anyone with access to your browser profile may be able to read them.
- **No sync or backup.** There is no cloud sync, and the vault does not follow you between devices.

## Contributing

Issues and pull requests are welcome. Please run `npm run lint` and `npm run build` before submitting.

## License

MIT. See [LICENSE](LICENSE).
