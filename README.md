# Keep.Svn — Personal Document Vault (Flutter / Android · iOS)

This branch contains a **native Flutter** rewrite of the Keep.Svn UI: the same
design and behaviour as the React version, but built with **Dart** for
**Android and iOS** from a single codebase.

> **Offline-first.** Files stay in app-private storage on the device.
> No account. No cloud. No analytics. The only feature that uses the internet
> is the **Update** screen, which checks GitHub Releases.

## Features

- **Offline document vault** — import any file type or create text notes.
  Files are copied into `<appSupport>/keepsvn_vault/files/` with a JSON index.
- **Folders** — create, rename, delete folders; move documents in/out of them.
  Deleting a folder unfiles its documents instead of deleting them.
- **Browse & search** — search by title, tag, folder, note or category; rename;
  tag; categorize; attach notes; export; delete.
- **Inline preview** — images and text/code files render inline.
- **Customizable menu** — drag or use arrows to reorder, show/hide, rename and
  re-icon every menu entry; reset to defaults. Saved locally as JSON.
- **Update menu** — calls
  `https://api.github.com/repos/7edhee/Keep.Svn/releases/latest`, compares
  semver versions, shows release notes and links to the release / assets.
  The repository owner/name can be changed in Settings.
- **Themes** — light, dark and system, with the same colour palette as the web UI.
- **Selectable logo** — switch the header wordmark between black, monochrome
  and chrome styles in Settings.
- **App icon changer** — choose from **13 launcher icon themes** in Settings.
  On Android this uses activity aliases; on iOS it uses alternate app icons.
  The selected icon changes outside the app, on the home screen.
- **Credits** — shown in Settings. GitHub source details appear only in the
  Update menu.
- **No external assets** — no web fonts or remote images; works offline.

## Requirements

- Flutter **3.50+** (Dart **3.14+**)
- Android SDK / JDK for Android builds; Xcode on macOS for iOS builds

## Getting started

```bash
flutter pub get
flutter run      # pick an Android device/emulator or iOS simulator
```

## Build

```bash
flutter analyze
flutter test

flutter build apk --release            # Android APK
flutter build appbundle --release      # Play Store bundle
flutter build ios --release            # macOS + Xcode (configure signing)
```

Android uses the system file picker (Storage Access Framework), so documents
are copied into the app sandbox without broad storage permissions. The only
Android permission added is `INTERNET` for the update check. No special iOS
permissions are needed for picking files.

## Project structure

```
lib/
  main.dart                 App entry
  app.dart                  Navigation shell, theme, toast
  theme.dart                Palette + card themes from the web design
  models/                   AppSettings, MenuItemModel, StoredDocument, DocumentFolder
  services/
    document_store.dart     Offline vault + folders (file copies + JSON index)
    settings_service.dart   settings.json (atomic writes)
    update_service.dart     GitHub Releases check + semver compare
  screens/                  Home, Documents, Viewer, Customize, Update, Settings
  widgets/                  Dialogs/bottom sheet + card artwork painter
test/                       Unit tests (no device required)
```

## Privacy & security

- No at-rest encryption: files live in the app sandbox; rely on device lock
  and full-disk encryption.
- No network access except the user-triggered update check.
- No analytics, crash reporting, accounts or cloud sync.

## Release flow

The app version is `1.1.0` (`kAppVersion` in `lib/services/update_service.dart`
and `version:` in `pubspec.yaml`); the Android build number is `2`, so this APK
installs **as an update** over the previous `versionCode 1` release while
keeping the same `applicationId` (`com.keepsvn.keepsvn`). Keep the same signing
key for future releases. GitHub releases are at
https://github.com/7edhee/Keep.Svn/releases. Publish a new tag like `v1.2.0`
after bumping both values so the update menu detects it.

## License

MIT — see [LICENSE](LICENSE).
