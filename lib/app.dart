import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/app_settings.dart';
import 'models/menu_item.dart';
import 'models/stored_document.dart';
import 'screens/document_viewer_screen.dart';
import 'screens/documents_screen.dart';
import 'screens/home_screen.dart';
import 'screens/menu_customize_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/update_screen.dart';
import 'services/document_store.dart';
import 'services/settings_service.dart';
import 'theme.dart';

class RouteState {
  const RouteState(
    this.screen, {
    this.doc,
    this.folderId,
    this.autoAddMode,
    this.returnToSettings = false,
  });

  final String screen;
  final StoredDocument? doc;
  final String? folderId;
  final String? autoAddMode;
  final bool returnToSettings;
}

class KeepSvnApp extends StatefulWidget {
  const KeepSvnApp({super.key});

  @override
  State<KeepSvnApp> createState() => _KeepSvnAppState();
}

class _KeepSvnAppState extends State<KeepSvnApp> {
  final SettingsService _settingsService = SettingsService();
  final DocumentStore _store = DocumentStore();

  RouteState _route = const RouteState('home');
  AppSettings _settings = AppSettings.defaults();
  List<StoredDocument> _docs = <StoredDocument>[];
  List<DocumentFolder> _folders = <DocumentFolder>[];
  int _totalBytes = 0;
  bool _loading = true;
  String? _toast;

  @override
  void initState() {
    super.initState();
    _refreshStats();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateSystemChrome();
  }

  /// Keep status/navigation bar icons visible against the app background.
  void _updateSystemChrome() {
    final dark = _isDark;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: dark ? KColors.darkBg : KColors.bg,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
    ));
  }

  Future<void> _refreshStats() async {
    final settings = await _settingsService.load();
    final docs = await _store.list();
    final folders = await _store.listFolders();
    final bytes = await _store.totalBytes();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _docs = docs;
      _folders = folders;
      _totalBytes = bytes;
      _loading = false;
    });
  }

  bool get _isDark {
    if (_settings.theme == 'dark') return true;
    if (_settings.theme == 'light') return false;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  ThemeMode get _themeMode {
    if (_settings.theme == 'dark') return ThemeMode.dark;
    if (_settings.theme == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  void _goHome() {
    setState(() => _route = const RouteState('home'));
    _refreshStats();
  }

  void _notify(String message) {
    setState(() => _toast = message);
  }

  Future<void> _setTheme(String theme) async {
    final settings = await _settingsService.load();
    await _settingsService.save(settings.copyWith(theme: theme));
    if (!mounted) return;
    setState(() => _settings = settings.copyWith(theme: theme));
    _updateSystemChrome();
  }

  Future<void> _setLogo(String style) async {
    final settings = await _settingsService.load();
    await _settingsService.save(settings.copyWith(logoStyle: style));
    if (!mounted) return;
    setState(() => _settings = settings.copyWith(logoStyle: style));
  }

  void _toggleTheme() => _setTheme(_isDark ? 'light' : 'dark');

  void _selectMenuItem(MenuItemModel item) {
    switch (item.id) {
      case 'documents':
        setState(() => _route = const RouteState('documents'));
        break;
      case 'add':
        setState(
            () => _route = const RouteState('documents', autoAddMode: 'sheet'));
        break;
      case 'update':
        setState(() => _route = const RouteState('update'));
        break;
      case 'customize':
        setState(
            () => _route = const RouteState('customize', returnToSettings: false));
        break;
      case 'settings':
        setState(() => _route = const RouteState('settings'));
        break;
    }
  }

  void _openCustomize({required bool fromSettings}) {
    setState(() => _route = RouteState(
          'customize',
          returnToSettings: fromSettings,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Keep.Svn',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(dark: false),
      darkTheme: buildTheme(dark: true),
      themeMode: _themeMode,
      home: Stack(
        children: <Widget>[
          _screen(),
          if (_toast != null)
            Positioned(
              bottom: 28,
              left: 24,
              right: 24,
              child: Center(
                child: Material(
                  color: _isDark ? Colors.white : KColors.ink,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    child: Text(
                      _toast!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _isDark ? KColors.ink : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      builder: (BuildContext context, Widget? child) {
        if (_toast == null) return child ?? const SizedBox.shrink();
        return _ToastDismiss(
          onTap: () => setState(() => _toast = null),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }

  String? _folderNameFor(StoredDocument? doc) {
    if (doc == null || doc.folderId == null) return null;
    final names = _folders
        .where((DocumentFolder f) => f.id == doc.folderId)
        .map((DocumentFolder f) => f.name)
        .toList();
    return names.isEmpty ? null : names.first;
  }

  Widget _screen() {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    switch (_route.screen) {
      case 'home':
        return HomeScreen(
          settings: _settings,
          docs: _docs,
          folders: _folders,
          totalBytes: _totalBytes,
          isDark: _isDark,
          onToggleTheme: _toggleTheme,
          onSelectMenuItem: _selectMenuItem,
          onOpenDocument: (doc) =>
              setState(() => _route = RouteState('viewer', doc: doc)),
          onOpenFolder: (id) => setState(
              () => _route = RouteState('documents', folderId: id)),
          onQuickAddFile: () => setState(
              () => _route = const RouteState('documents', autoAddMode: 'file')),
          onQuickAddNote: () => setState(
              () => _route = const RouteState('documents', autoAddMode: 'note')),
          onQuickNewFolder: () => setState(
              () => _route = const RouteState('documents', autoAddMode: 'folder')),
          onOpenCustomize: () => _openCustomize(fromSettings: false),
          onOpenSettings: () =>
              setState(() => _route = const RouteState('settings')),
        );
      case 'documents':
        return DocumentsScreen(
          store: _store,
          isDark: _isDark,
          autoAddMode: _route.autoAddMode,
          initialFolderId: _route.folderId,
          onBack: _goHome,
          onOpenDocument: (doc) =>
              setState(() => _route = RouteState('viewer', doc: doc)),
          onVaultChanged: _refreshStats,
          onNotify: _notify,
        );
      case 'viewer':
        return DocumentViewerScreen(
          store: _store,
          doc: _route.doc!,
          folderName: _folderNameFor(_route.doc),
          isDark: _isDark,
        );
      case 'customize':
        return MenuCustomizeScreen(
          isDark: _isDark,
          onBack: () {
            if (_route.returnToSettings) {
              setState(() => _route = const RouteState('settings'));
            } else {
              _goHome();
            }
          },
          onSaved: _refreshStats,
          onNotify: _notify,
        );
      case 'update':
        return UpdateScreen(
          settings: _settings,
          isDark: _isDark,
          onBack: _goHome,
        );
      case 'settings':
        return SettingsScreen(
          isDark: _isDark,
          onBack: _goHome,
          onOpenCustomize: () => _openCustomize(fromSettings: true),
          onVaultChanged: _refreshStats,
          onThemeChange: _setTheme,
          onLogoChange: _setLogo,
          onNotify: _notify,
        );
      default:
        return const Scaffold(body: Center(child: Text('Unknown screen')));
    }
  }
}

/// Dismisses the toast when the user taps anywhere.
class _ToastDismiss extends StatelessWidget {
  const _ToastDismiss({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: child,
    );
  }
}
