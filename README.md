# Offline Docs — Personal Document Vault

A cross-platform **Android + iOS** app (one Flutter codebase) for storing
personal documents. Built around a simple promise:

> **Your files stay on your device. No account. No cloud. No analytics.**
> The app works **fully offline** — the only feature that ever touches the
> internet is the optional **Update** check, which reads GitHub Releases.

## Features

- **Store personal documents** — import any file type (PDF, images, text, etc.);
  files are **copied into app-private storage** on the device. Add plain-text
  notes too.
- **Offline-first** — no network is required for anything except checking for
  app updates. No login, no sync, no telemetry.
- **Browse & search** — search across title, original name, tags, category and
  notes; rename; tag; categorize; attach a note; delete.
- **Inline preview** — images render inline; text/code/JSON/CSV files are shown
  as text; other types show metadata.
- **Customizable menu** — reorder (drag & drop), show/hide, rename, and change
  the icon of every menu entry; reset to defaults. Persisted locally.
- **Update menu (GitHub Releases)** — checks
  `https://api.github.com/repos/<owner>/<repo>/releases/latest` for a newer
  version than the installed app, shows release notes, and opens the release /
  download page in your browser. The GitHub repo (owner + name) is configurable
  in **Settings**. See [Update checks](#update-checks).
- **Light & dark** themes, Material 3.

## Requirements

- [Flutter](https://flutter.dev) **3.50+** (stable), which includes Dart **3.14+**.
- Android SDK for Android builds; Xcode (macOS) for iOS builds.

## Getting started

```bash
git clone <your-github-url>
cd offline-personal-docs
flutter pub get
flutter run            # choose an Android/iOS device or emulator
```

## Building releases

```bash
# Android
flutter build apk --release            # or: flutter build appbundle --release

# iOS (macOS + Xcode; configure signing in Xcode)
flutter build ipa --release           # unsigned build: flutter build ios --release --no-codesign
```

### Android permissions

Only `android.permission.INTERNET` is requested (for the update check).
Document access uses the system file picker (Storage Access Framework); files
are **copied into the app sandbox**, so no broad storage permission is needed.

### iOS permissions

No special permissions are required for the document picker. Files are copied
into the app sandbox. (Optionally set `UIFileSharingEnabled` /
`LSSupportsOpeningDocumentsInPlace` in `ios/Runner/Info.plist` if you want users
to manage files from the Files app.)

## Update checks

The **Update** menu uses GitHub's public REST API, **no token required for a
public repository**:

```
GET https://api.github.com/repos/<owner>/<repo>/releases/latest
```

- Versions are compared as semver (a leading `v` and `+build` are ignored;
  `1.0.0-beta` sorts before `1.0.0`).
- Create releases with tags like `v1.2.0`. The included
  [`.github/workflows/release.yml`](.github/workflows/release.yml) builds
  Android APK + iOS (unsigned) artifacts and attaches them to a GitHub Release
  when you push a `v*` tag.
- The app's own version comes from `pubspec.yaml` (`version: 1.0.0+1`).
- Point the app at a different repo in **Settings → Update source**.
- **Private repos** require a token; the built-in checker uses unauthenticated
  requests, so publish releases from a public repo for the update menu to work.
- **Offline** → the check fails gracefully with a clear message; nothing else
  is affected.

## Customizable menu

Menu entries are stored in `settings.json` in app-private storage. Each entry:
`{ id, label, iconName, visible, order }`. Icons are a curated Material set
(`kMenuIcons`). Unknown icon names fall back to a circle. New entries added in
future app versions are merged in automatically; missing entries reset to
defaults on load.

## Where your data lives

- Documents: `<app-support>/vault/files/`
- Index: `<app-support>/vault/index.json`
- Settings: `<app-support>/settings.json`

All app-private. Nothing is written to shared/public storage and nothing is
uploaded.

## Security & privacy

- **No at-rest encryption.** Files are stored in the app sandbox; rely on
  device lock + full-disk encryption. Do not store secrets you cannot afford to
  lose. (At-rest encryption is a planned addition.)
- **No network** except the explicit, user-triggered update check.
- **No analytics, crash reporting, accounts, or third-party SDKs** beyond the
  small set listed in `pubspec.yaml`.

## Project structure

```
lib/
  main.dart                 App entry + theme
  models/                   StoredDocument, MenuItemModel, AppSettings
  services/
    document_store.dart     Offline vault (copy file, JSON index, CRUD)
    settings_service.dart   Persist settings.json (atomic writes)
    update_service.dart     GitHub Releases check + semver compare
  screens/                  Home, Documents, Viewer, Customize, Update, Settings
test/                       Unit tests (pure Dart, no device)
android/  ios/              Platform scaffolds (generated by `flutter create`)
.github/workflows/          CI + release workflows
scripts/                    publish helper
```

## Continuous integration

- [`ci.yml`](.github/workflows/ci.yml): `flutter analyze`, `flutter test`,
  Android APK build, iOS `--no-codesign` build.
- [`release.yml`](.github/workflows/release.yml): on `v*` tags, build + publish
  a GitHub Release (which the in-app update checker reads).

## Publishing to GitHub

With the [GitHub CLI](https://cli.github.com):

```bash
gh auth login
./scripts/publish.sh my-username offline-personal-docs public   # or: bash scripts/publish.sh
```

Or manually:

```bash
git init && git add . && git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/<you>/offline-personal-docs.git
git push -u origin main
```

> If your GitHub user/org differs from `7edhee`, update
> **Settings → Update source → Repository owner** (and
> `AppSettings.defaults()` in `lib/models/app_settings.dart`).

## License

MIT — see [LICENSE](LICENSE).
