<div align="center">

  <!-- Animated versions are generated from assets/banner.png and assets/logo.png -->
  <img src="assets/banner.png" alt="Keep.Svn â€” offline personal document vault" width="100%">
  <br>

 

  [![Release](https://img.shields.io/github/v/release/7edhee/Keep.Svn?style=for-the-badge&color=E04726&label=version)](https://github.com/7edhee/Keep.Svn/releases/latest)
  [![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-34A853?style=for-the-badge)](https://github.com/7edhee/Keep.Svn)
  [![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
  [![Offline](https://img.shields.io/badge/offline--first-yes-success?style=for-the-badge)](https://github.com/7edhee/Keep.Svn#privacy--security)
  [![License](https://img.shields.io/badge/license-MIT-blue?style=for-the-badge)](LICENSE)
  [![Downloads](https://img.shields.io/github/downloads/7edhee/Keep.Svn/v1.1.0/total?style=for-the-badge&color=E04726)](https://github.com/7edhee/Keep.Svn/releases/latest)

  <h3>Your documents. Your device. No cloud.</h3>

  <p>
    <b>Keep.Svn</b> is an offline-first personal document vault for
    <b>Android</b> and <b>iOS</b>, built with Flutter and Dart. It keeps your
    files in app-private storage, never uploads them, and keeps working when
    you have no internet at all.
  </p>

  <a href="https://github.com/7edhee/Keep.Svn/releases/latest">
     <img src="assets/logo.png" alt="Keep.Svn logo" width="120">
  <br>
    <img src="https://img.shields.io/badge/%E2%86%93-Download%20APK-E04726?style=for-the-badge" alt="Download APK">
  </a>

</div>

---

## âœ¨ Features

| Feature | What it does |
|---|---|
| ðŸ“ **Offline vault** | Imports any file type or note; files are copied into app-private storage (`keepsvn_vault/files`) with a JSON index. |
| ðŸ—‚ **Folders** | Create, rename and delete folders. Deleting a folder unfiles its documents â€” it never deletes them. |
| ðŸ” **Search & organize** | Rename, tag, categorize, attach notes, move between folders, and search across titles, tags, folders, categories and notes. |
| ðŸ–¼ **Previews & export** | Inline image/text previews plus system share-sheet export. |
| ðŸŽ› **Customizable menu** | Drag to reorder, rename, re-icon, show/hide menu cards, and reset to defaults. |
| ðŸŒ— **Themes & logo** | Light, dark and system themes with black, monochrome and chrome header logo styles. |
| dYZ? **App icon changer** | Pick from **13 launcher icon themes** in Settings. Android uses activity aliases; iOS uses alternate app icons. The selected icon changes on the home screen. |
| â¬†ï¸ **Update menu** | Checks GitHub Releases for newer semver tags and opens release notes/assets. This is the **only** network call in the app. |
| ðŸ”’ **Privacy first** | No accounts, no analytics, no cloud sync, no telemetry. |

---

## ðŸ“± App preview

<div align="center">
  <img src="assets/banner.gif" alt="Keep.Svn app preview" width="100%">
</div>

> The banner above is animated. It is generated from `assets/banner.png`;
> the original PNG is kept in the repo as a static fallback.

---

## ðŸš€ Install

### Android
1. Download the latest APK from [Releases](https://github.com/7edhee/Keep.Svn/releases/latest).
2. Open the APK on Android 7.0+ and accept the install prompt.
3. Allow installs from unknown sources if Android asks.

### iOS
The iOS source is in `ios/` but a signed IPA requires macOS, Xcode and an
Apple developer account. Clone the repo and build with:

```bash
flutter build ios --release
```

---

## ðŸ›  Build from source

```bash
git clone https://github.com/7edhee/Keep.Svn.git
cd Keep.Svn
git checkout flutter-android
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Requirements: Flutter **3.50+**, Dart **3.14+**, Android SDK 36, JDK 17.
iOS builds additionally need macOS + Xcode.

---

## ðŸ§  Project structure

```text
lib/
  main.dart                  Entry point
  app.dart                   Navigation shell, theme, toast
  theme.dart                 Palette + card themes
  models/                    AppSettings, MenuItemModel, StoredDocument, DocumentFolder
  services/
    document_store.dart      Offline vault + folders (file copies + JSON index)
    settings_service.dart    settings.json (atomic writes)
    update_service.dart      GitHub Releases check + semver compare
  screens/                   Home, Documents, Viewer, Customize, Update, Settings
  widgets/                   Dialogs, bottom sheet, card artwork, animated logo
test/                        Unit tests â€” no device required
android/ ios/                Native platform projects
```

---

## ðŸ” Privacy & security

- **No network** except the user-triggered **Update** check.
- **No at-rest encryption:** files live in the app sandbox. Rely on device lock
  and full-disk encryption.
- No analytics, crash reporting, accounts or third-party tracking SDKs.
- The GitHub repository owner/name is configured only in the Update menu and
  shown there â€” it is hidden from Settings.

---

## ðŸ· Release flow

The app version is defined in `pubspec.yaml` (`version: 1.1.0+2`) and `kAppVersion` in
`lib/services/update_service.dart` (`1.1.0`). The Android `versionCode` is **2**, so the
current APK installs as an **update** over the previous `versionCode 1` release while
keeping the same package (`com.keepsvn.keepsvn`). Use the same signing key for future releases.

Publish releases with tags like `v1.1.0`; the in-app update checker compares those tags
semver-style and ignores a leading `v` and `+build` metadata.

---

## ðŸ™ Credits

- Built with **Flutter** and **Dart**.
- Icons by the **Material Design** team.
- Badges by **Shields.io**.
- Your documents stay on your device â€” that is the whole point.

---
<a id="contributors"></a>

## ðŸ™Œ Contributors

Keep.Svn is built and maintained by:

<div align="center">

  <a href="https://github.com/7edhee">
    <img src="https://avatars.githubusercontent.com/u/224903460?v=4&s=80"
         width="80" alt="7edhee">
  </a>

  <br>

  **[7edhee](https://github.com/7edhee)** â€” author & maintainer Â· 20 commits

</div>

| Contributor | Role | Contributions |
|---|---|---|
| [7edhee](https://github.com/7edhee) | Author / maintainer | 20 |

> Want your name here? Open a pull request against the `flutter-android`
> branch â€” every meaningful contribution is welcome.

_Contributor counts are sourced from GitHub and may change over time._

## ðŸ“„ License

MIT â€” see [LICENSE](LICENSE).

<div align="center">
  <sub>Made for people who want their documents to stay their own.</sub>
</div>
