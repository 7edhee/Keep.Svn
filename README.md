<img src="assets/logo.png" alt="Keep.Svn app icon" width="200" height="200" align="left" />

<h1>Keep.Svn</h1>
<h3>An offline-first personal document vault for your browser</h3>

<p>
  <a href="https://github.com/7edhee/Keep.Svn/releases"><img src="https://img.shields.io/github/v/release/7edhee/Keep.Svn?style=for-the-badge&labelColor=0d1117" alt="Latest release" /></a>
  <a href="https://github.com/7edhee/Keep.Svn/blob/main/LICENSE"><img src="https://img.shields.io/github/license/7edhee/Keep.Svn?style=for-the-badge&labelColor=0d1117" alt="License" /></a>
  <a href="https://github.com/7edhee/Keep.Svn/stargazers"><img src="https://img.shields.io/github/stars/7edhee/Keep.Svn?style=for-the-badge&labelColor=0d1117" alt="Stars" /></a>
</p>

<br clear="left" />

<br>

<p>
  <img src="https://img.shields.io/badge/React-20232A?style=for-the-badge&logo=react&logoColor=61DAFB" alt="React" height="32" />
  <img src="https://img.shields.io/badge/TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white" alt="TypeScript" height="32" />
  <img src="https://img.shields.io/badge/Vite-646CFF?style=for-the-badge&logo=vite&logoColor=white" alt="Vite" height="32" />
  <img src="https://img.shields.io/badge/Tailwind_CSS-06B6D4?style=for-the-badge&logo=tailwindcss&logoColor=white" alt="Tailwind CSS" height="32" />
</p>

<br>

> [!WARNING]
> <details>
>   <summary>Keep.Svn is not encrypted, and browser storage can be cleared.</summary>
>   <p>Files are stored as-is in IndexedDB, so anyone with access to your browser profile may be able to read them. Clearing site data, or the browser reclaiming space under storage pressure, can permanently delete your documents. There is no cloud sync and no backup, so keep separate copies of anything important.</p>
> </details>
>
> Your vault is tied to the browser profile and site origin. A different browser, profile or URL will not see it.

<!---
Screenshots section - add images here later.
---
<div align="center">

<h1><a id="screenshots"></a>Screenshots</h1>

<img src="assets/screenshots/screenshot_1.png" alt="Home screen" width="30%" />
<img src="assets/screenshots/screenshot_2.png" alt="Documents screen" width="30%" />
<img src="assets/screenshots/screenshot_3.png" alt="Viewer screen" width="30%" />

</div>
-->

<div align="center">
<h1>Features</h1>
</div>

- Your files stay on your device. No account, no cloud, no analytics
- Works fully offline. The only feature that ever touches the internet is the optional Update check, which reads GitHub Releases
- Store documents of any file type (PDF, images, text, etc.), copied into browser-private IndexedDB storage (`keep_svn_vault`)
- Add plain-text notes
- Browse and search by title, original filename, tags, category and notes
- Rename, tag, categorize, attach a note to, or delete any document
- Inline preview: images render inline, text, code, JSON and CSV files show as text, and other types show metadata
- Customizable menu: reorder (drag and drop or move controls), show/hide, rename, and change the icon of every menu entry, with reset to defaults any time (saved in `localStorage`)
- Update menu: checks `https://api.github.com/repos/<owner>/<repo>/releases/latest` for a newer version, shows release notes, and links to release assets
- Configurable GitHub owner and repo name for update checks in **Settings**
- Light and dark themes that follow your system preference

> [!TIP]
> <p>Everything runs locally. The update check is the only network request the app ever makes.</p>

<br>

<div align="center">

<h1><a id="get-started"></a>Get started</h1>

<p>Requires <a href="https://nodejs.org/">Node.js</a> and npm.</p>

</div>

```bash
git clone https://github.com/7edhee/Keep.Svn.git
cd Keep.Svn
npm install
npm run dev
```

Then open the local URL that Vite prints in the terminal.

<div align="center">

<h3>Scripts</h3>

<table>
  <thead>
    <tr>
      <th align="center">Command</th>
      <th align="center">What it does</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center"><code>npm run dev</code></td>
      <td>Start the development server</td>
    </tr>
    <tr>
      <td align="center"><code>npm run lint</code></td>
      <td>Run the linter</td>
    </tr>
    <tr>
      <td align="center"><code>npm run build</code></td>
      <td>Create a production build</td>
    </tr>
  </tbody>
</table>
</div>

<br>

<div align="center">

<h1><a id="project-structure"></a>Project structure</h1>

</div>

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

<br>

<div align="center">

<h1><a id="privacy"></a>Privacy and data storage</h1>

</div>

- Documents and settings are stored only in your browser, on your device
- The only network request the app makes is the optional update check to the GitHub API
- Data is tied to the browser profile and site origin, so a different browser, profile or URL will not see your vault

<div align="center">

<h3>Limitations</h3>

<table>
  <thead>
    <tr>
      <th align="center">Limitation</th>
      <th align="center">Details</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center">Browser storage can be cleared</td>
      <td>Clearing site data, or the browser reclaiming space under storage pressure, can permanently delete your documents. Keep separate copies of anything important.</td>
    </tr>
    <tr>
      <td align="center">Not encrypted</td>
      <td>Files are stored as-is in IndexedDB, so anyone with access to your browser profile may be able to read them.</td>
    </tr>
    <tr>
      <td align="center">No sync or backup</td>
      <td>There is no cloud sync, and the vault does not follow you between devices.</td>
    </tr>
  </tbody>
</table>
</div>

<br>

<div align="center">

<h1>Built with</h1>

Keep.Svn uses these projects.

<table>
  <thead>
    <tr>
      <th align="center">Project</th>
      <th align="center">Contribution</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center"><a href="https://react.dev/">React</a> + <a href="https://www.typescriptlang.org/">TypeScript</a></td>
      <td>UI and type-safe application code</td>
    </tr>
    <tr>
      <td align="center"><a href="https://vite.dev/">Vite</a></td>
      <td>Development server and production builds</td>
    </tr>
    <tr>
      <td align="center"><a href="https://tailwindcss.com/">Tailwind CSS v4</a></td>
      <td>Styling and light/dark themes</td>
    </tr>
    <tr>
      <td align="center">IndexedDB</td>
      <td>Offline document storage</td>
    </tr>
    <tr>
      <td align="center">localStorage</td>
      <td>Settings and menu customization</td>
    </tr>
  </tbody>
</table>
</div>

<br>

<div align="center">
<h1>Contributors</h1>
<p>Issues and pull requests are welcome. Please run <code>npm run lint</code> and <code>npm run build</code> before submitting.</p>
<a href="https://github.com/7edhee/Keep.Svn/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=7edhee/Keep.Svn" alt="Contributors" />
</a>
</div>

<br>

> [!NOTE]
> <h2>License</h2>
> <p>Keep.Svn is released under the MIT License. See <a href="LICENSE">LICENSE</a>.</p>

<br/>

<div align="center">

**Developed by [7edhee](https://github.com/7edhee)**

</div>
