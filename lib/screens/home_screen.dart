import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_settings.dart';
import '../models/menu_item.dart';
import '../models/stored_document.dart';
import '../services/update_service.dart';
import '../theme.dart';
import '../widgets/app_dialog.dart';
import '../widgets/card_artwork.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.docs,
    required this.folders,
    required this.totalBytes,
    required this.isDark,
    required this.onToggleTheme,
    required this.onSelectMenuItem,
    required this.onOpenDocument,
    required this.onOpenFolder,
    required this.onQuickAddFile,
    required this.onQuickAddNote,
    required this.onQuickNewFolder,
    required this.onOpenCustomize,
    required this.onOpenSettings,
  });

  final AppSettings settings;
  final List<StoredDocument> docs;
  final List<DocumentFolder> folders;
  final int totalBytes;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final void Function(MenuItemModel item) onSelectMenuItem;
  final void Function(StoredDocument doc) onOpenDocument;
  final void Function(String folderId) onOpenFolder;
  final VoidCallback onQuickAddFile;
  final VoidCallback onQuickAddNote;
  final VoidCallback onQuickNewFolder;
  final VoidCallback onOpenCustomize;
  final VoidCallback onOpenSettings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _step = 0;
  bool _dragging = false;
  double _dragOffsetPx = 0;
  bool _menuOpen = false;
  String _query = '';
  String? _selectedTag;
  bool _searchFocused = false;
  double? _dragStartY;
  int _wheelLockMs = 0;
  final FocusNode _searchFocusNode = FocusNode();

  List<MenuItemModel> get _visibleItems {
    final items = widget.settings.menuItems
        .where((MenuItemModel m) => m.visible)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return items;
  }

  int get _count => _visibleItems.length;
  int get _activeIndex =>
      _count > 0 ? ((_step % _count) + _count) % _count : 0;
  StoredDocument? get _latestDoc =>
      widget.docs.isEmpty ? null : widget.docs.first;
  bool get _isSearching =>
      _query.trim().isNotEmpty || _selectedTag != null;

  List<String> get _allTags {
    final set = <String>{};
    for (final doc in widget.docs) {
      for (final tag in doc.tags) {
        final t = tag.trim();
        if (t.isNotEmpty) set.add(t);
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  Map<String, DocumentFolder> get _folderMap =>
      <String, DocumentFolder>{for (final f in widget.folders) f.id: f};

  List<StoredDocument> get _filteredDocs {
    var q = _query.trim().toLowerCase();
    if (q.startsWith('#')) q = q.substring(1);
    return widget.docs.where((StoredDocument doc) {
      if (_selectedTag != null &&
          !doc.tags.any((String t) => t.trim() == _selectedTag)) {
        return false;
      }
      if (q.isEmpty) return true;
      final folderName = doc.folderId != null
          ? (_folderMap[doc.folderId]?.name ?? '').toLowerCase()
          : '';
      return doc.title.toLowerCase().contains(q) ||
          doc.tags.any((String t) => t.toLowerCase().contains(q)) ||
          folderName.contains(q);
    }).toList();
  }

  List<DocumentFolder> get _filteredFolders {
    if (_selectedTag != null) return const <DocumentFolder>[];
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return const <DocumentFolder>[];
    return widget.folders
        .where((DocumentFolder f) => f.name.toLowerCase().contains(q))
        .toList();
  }

  void _circulateBy(int delta) {
    if (_count <= 1) return;
    setState(() => _step += delta);
  }

  void _finishDrag(double dy) {
    if (_dragStartY == null) return;
    final delta = dy - _dragStartY!;
    _dragStartY = null;
    setState(() {
      _dragging = false;
      _dragOffsetPx = 0;
    });
    if (delta < -28) _circulateBy(1);
    if (delta > 28) _circulateBy(-1);
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (_menuOpen) setState(() => _menuOpen = false);
        FocusScope.of(context).unfocus();
      },
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        body: Container(
          color: widget.isDark ? KColors.darkOuter : KColors.outer,
          child: Center(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final wide = constraints.maxWidth >= 500;
                final phoneWidth =
                    wide ? 412.0 : constraints.maxWidth;
                final phoneHeight = wide
                    ? math.min(860.0, constraints.maxHeight - 32)
                    : constraints.maxHeight;
                return Container(
                  width: phoneWidth,
                  height: phoneHeight,
                  decoration: BoxDecoration(
                    color: widget.isDark ? KColors.darkBg : KColors.bg,
                    borderRadius:
                        BorderRadius.circular(wide ? 38 : 0),
                    border: Border.all(
                      color: widget.isDark
                          ? KColors.darkBorder
                          : const Color(0x1A000000),
                    ),
                    boxShadow: wide
                        ? <BoxShadow>[
                            BoxShadow(
                              color: widget.isDark
                                  ? const Color(0xA6000000)
                                  : const Color(0x1F000000),
                              blurRadius: 70,
                              offset: const Offset(0, 24),
                            ),
                          ]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(wide ? 38 : 0),
                    child: Column(
                      children: <Widget>[
                        _header(),
                        _searchBar(),
                        Expanded(child: _main()),
                        _dock(),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final dark = widget.isDark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Keep.Svn',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.06,
                  letterSpacing: -0.03,
                  color: dark ? Colors.white : KColors.ink,
                ),
              ),
              Text(
                'Your Docs',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.06,
                  letterSpacing: -0.03,
                  color: dark
                      ? Colors.white.withValues(alpha: 0.4)
                      : KColors.lightGray,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            tooltip: dark ? 'Switch to light theme' : 'Switch to dark theme',
            icon: Icon(
              dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
              size: 20,
              color: dark
                  ? Colors.white.withValues(alpha: 0.7)
                  : KColors.ink.withValues(alpha: 0.7),
            ),
            onPressed: widget.onToggleTheme,
          ),
          Stack(
            children: <Widget>[
              IconButton(
                tooltip: 'Quick menu',
                icon: Icon(
                  Icons.keyboard_arrow_down,
                  size: 22,
                  color: dark
                      ? Colors.white.withValues(alpha: 0.7)
                      : KColors.ink.withValues(alpha: 0.7),
                ),
                onPressed: () =>
                    setState(() => _menuOpen = !_menuOpen),
              ),
              if (_menuOpen)
                Positioned(
                  top: 48,
                  right: 0,
                  child: Material(
                    elevation: 12,
                    color: dark ? const Color(0xFF1A1C21) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: dark
                            ? KColors.darkBorder
                            : const Color(0x1A000000),
                      ),
                    ),
                    child: Container(
                      width: 192,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (_latestDoc != null)
                            _menuAction(
                              'Latest: ${_latestDoc!.title}',
                              () {
                                setState(() => _menuOpen = false);
                                widget.onOpenDocument(_latestDoc!);
                              },
                            ),
                          ...widget.folders.take(4).map(
                                (DocumentFolder folder) => _menuAction(
                                  folder.name,
                                  () {
                                    setState(() => _menuOpen = false);
                                    widget.onOpenFolder(folder.id);
                                  },
                                  leading: Icons.folder_outlined,
                                ),
                              ),
                          _menuAction('Customize menu', () {
                            setState(() => _menuOpen = false);
                            widget.onOpenCustomize();
                          }),
                          _menuAction('Settings', () {
                            setState(() => _menuOpen = false);
                            widget.onOpenSettings();
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _menuAction(String label, VoidCallback onTap, {IconData? leading}) {
    final dark = widget.isDark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              Icon(leading, size: 14, color: dark ? Colors.white54 : KColors.muted),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: dark ? Colors.white : KColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    final dark = widget.isDark;
    final tags = _allTags;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
      child: Column(
        children: <Widget>[
          TextField(
            onChanged: (String value) => setState(() => _query = value),
            onTap: () => setState(() => _searchFocused = true),
            onEditingComplete: () => setState(() => _searchFocused = false),
            focusNode: _searchFocusNode,
            decoration: InputDecoration(
              hintText: 'Search by title or tag',
              hintStyle: TextStyle(
                fontSize: 14,
                color: dark ? Colors.white54 : const Color(0xFF9A9AA0),
              ),
              filled: true,
              fillColor: dark ? const Color(0xFF1A1C21) : Colors.white,
              prefixIcon: Icon(
                Icons.search,
                size: 18,
                color: dark ? Colors.white54 : const Color(0xFF8A8A8F),
              ),
              suffixIcon: _isSearching
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => setState(() {
                        _query = '';
                        _selectedTag = null;
                      }),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: dark ? KColors.darkBorder : const Color(0x1A000000),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: dark ? KColors.darkBorder : const Color(0x1A000000),
                ),
              ),
            ),
            style: TextStyle(fontSize: 14, color: dark ? Colors.white : KColors.ink),
          ),
          if (tags.isNotEmpty && (_searchFocused || _isSearching))
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tags.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (BuildContext context, int index) {
                  if (index == 0) {
                    final active = _selectedTag == null;
                    return _tagChip(
                      'All tags',
                      active,
                      () => setState(() => _selectedTag = null),
                    );
                  }
                  final tag = tags[index - 1];
                  final active = _selectedTag == tag;
                  return _tagChip('#$tag', active, () {
                    setState(() {
                      _selectedTag = active ? null : tag;
                    });
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _tagChip(String label, bool active, VoidCallback onTap) {
    final dark = widget.isDark;
    return Align(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? (dark ? Colors.white : KColors.ink)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w600 : FontWeight.normal,
              color: active
                  ? (dark ? KColors.ink : Colors.white)
                  : (dark ? Colors.white60 : const Color(0xFF666666)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _main() {
    if (_isSearching) return _searchResults();
    if (_count == 0) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'No visible cards.',
              style: TextStyle(
                fontSize: 14,
                color: widget.isDark ? Colors.white54 : KColors.muted,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: widget.onOpenCustomize,
              child: const Text('Customize menu'),
            ),
          ],
        ),
      );
    }
    return _deck();
  }

  Widget _searchResults() {
    final dark = widget.isDark;
    final folders = _filteredFolders;
    final docs = _filteredDocs;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              '${folders.length + docs.length} '
              '${folders.length + docs.length == 1 ? 'result' : 'results'}',
              style: TextStyle(
                fontSize: 12,
                color: dark ? Colors.white54 : KColors.muted,
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                _query = '';
                _selectedTag = null;
              }),
              child: Text(
                'Done',
                style: TextStyle(
                  fontSize: 12,
                  color: dark ? Colors.white : KColors.ink,
                ),
              ),
            ),
          ],
        ),
        if (folders.isEmpty && docs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                widget.docs.isEmpty && widget.folders.isEmpty
                    ? 'No documents stored yet.'
                    : 'No folders or documents match your search.',
                style: TextStyle(
                  fontSize: 12,
                  color: dark ? Colors.white54 : KColors.muted,
                ),
              ),
            ),
          )
        else
          Column(
            children: <Widget>[
              ...folders.map(
                (DocumentFolder folder) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _squareIcon(Icons.folder_outlined),
                  title: Text(
                    folder.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: dark ? Colors.white : KColors.ink,
                    ),
                  ),
                  subtitle: Text(
                    'Folder · ${widget.docs.where((d) => d.folderId == folder.id).length} docs',
                    style: TextStyle(
                      fontSize: 12,
                      color: dark ? Colors.white54 : KColors.muted,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right,
                      size: 18, color: dark ? Colors.white38 : const Color(0xFF9A9AA0)),
                  onTap: () {
                    setState(() {
                      _query = '';
                      _selectedTag = null;
                    });
                    widget.onOpenFolder(folder.id);
                  },
                ),
              ),
              ...docs.map(
                (StoredDocument doc) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _squareIcon(
                    doc.isImage
                        ? Icons.image_outlined
                        : doc.isText
                            ? Icons.article_outlined
                            : Icons.insert_drive_file_outlined,
                  ),
                  title: Text(
                    doc.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: dark ? Colors.white : KColors.ink,
                    ),
                  ),
                  subtitle: Text(
                    <String>[
                      formatBytes(doc.sizeBytes),
                      if (doc.folderId != null)
                        _folderMap[doc.folderId]?.name ?? '',
                      ...doc.tags,
                    ].where((String s) => s.isNotEmpty).join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      color: dark ? Colors.white54 : KColors.muted,
                    ),
                  ),
                  onTap: () => widget.onOpenDocument(doc),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _squareIcon(IconData icon) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: widget.isDark ? Colors.white10 : const Color(0xFFEAE9E4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 18, color: widget.isDark ? Colors.white : KColors.ink),
    );
  }

  Widget _deck() {
    final items = _visibleItems;
    final sorted = items.asMap().entries.toList()
      ..sort((MapEntry<int, MenuItemModel> a, MapEntry<int, MenuItemModel> b) {
        int z(MapEntry<int, MenuItemModel> e) {
          final off = _offsetFor(e.key, _activeIndex, items.length);
          return 40 - (abs(off + _dragOffsetPx / 130) * 10).round();
        }

        return z(a).compareTo(z(b));
      });

    return Focus(
      autofocus: true,
      onKeyEvent: (FocusNode node, KeyEvent event) {
        if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
            event.logicalKey == LogicalKeyboardKey.arrowRight) {
          _circulateBy(1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
            event.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _circulateBy(-1);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Listener(
        onPointerDown: (PointerDownEvent e) => _dragStartY = e.position.dy,
        onPointerMove: (PointerMoveEvent e) {
          if (_dragStartY == null) return;
          setState(() {
            _dragging = true;
            _dragOffsetPx =
                (e.position.dy - _dragStartY!).clamp(-96.0, 96.0);
          });
        },
        onPointerUp: (PointerUpEvent e) => _finishDrag(e.position.dy),
        onPointerCancel: (PointerCancelEvent _) => setState(() {
          _dragStartY = null;
          _dragging = false;
          _dragOffsetPx = 0;
        }),
        onPointerSignal: (PointerSignalEvent e) {
          if (e is! PointerScrollEvent) return;
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - _wheelLockMs < 210 || e.scrollDelta.dy.abs() <= 14) return;
          _wheelLockMs = now;
          _circulateBy(e.scrollDelta.dy > 0 ? 1 : -1);
        },
        child: Stack(
          children: sorted
              .map(
                (MapEntry<int, MenuItemModel> entry) => Positioned.fill(
                  child: Center(
                    child: _card(entry.value, entry.key),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  static double abs(double value) => value < 0 ? -value : value;

  static int _offsetFor(int index, int active, int count) {
    var signed = index - active;
    if (signed > count / 2) signed -= count;
    if (signed < -count / 2) signed += count;
    return signed;
  }

  Widget _card(MenuItemModel item, int index) {
    final signed = _offsetFor(index, _activeIndex, _count);
    final continuous = signed + _dragOffsetPx / 130;
    final absOffset = abs(continuous);
    final isFront = signed == 0;
    final translateY = continuous == 0
        ? 0.0
        : continuous < 0
            ? continuous * 27 - 10
            : continuous * 25 + 8;
    final scale = math.max(0.74, 1 - absOffset * 0.065);
    final opacity = absOffset > 2.6 ? 0.85 : 1.0;
    final theme = themeForCard(item.id, index);
    final icon = iconForName(item.iconName);
    final footer = _footer(item);

    return Opacity(
      opacity: opacity,
      child: GestureDetector(
        onTap: () {
          if (_dragOffsetPx.abs() > 8) return;
          if (isFront) {
            widget.onSelectMenuItem(item);
          } else {
            _circulateBy(signed);
          }
        },
        child: AnimatedContainer(
          duration:
              _dragging ? Duration.zero : const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, translateY, 0)
            ..scaleByDouble(scale, scale, 1, 1),
          width: 300,
          height: 200,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.bg,
            border: Border.all(color: theme.border),
            borderRadius: BorderRadius.circular(22),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: widget.isDark
                    ? const Color(0x73000000)
                    : const Color(0x14000000),
                blurRadius: widget.isDark ? 38 : 30,
                offset: Offset(0, widget.isDark ? 16 : 12),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.text,
                      ),
                    ),
                  ),
                  Icon(icon, size: 16, color: theme.text.withValues(alpha: 0.75)),
                ],
              ),
              FittedBox(
                fit: BoxFit.contain,
                child: CardArtwork(id: item.id, accent: theme.accent),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          footer.$1,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.03,
                            color: theme.text,
                          ),
                        ),
                        if (footer.$2.isNotEmpty) ...<Widget>[
                          const SizedBox(width: 4),
                          Text(
                            footer.$2,
                            style: TextStyle(fontSize: 12, color: theme.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      footer.$3,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: theme.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, String, String) _footer(MenuItemModel item) {
    switch (item.id) {
      case 'documents':
        return (
          '${widget.docs.length}',
          widget.docs.length == 1 ? 'doc' : 'docs',
          widget.folders.isNotEmpty
              ? '${widget.folders.length} '
                  '${widget.folders.length == 1 ? 'folder' : 'folders'} · '
                  '${formatBytes(widget.totalBytes)}'
              : formatBytes(widget.totalBytes)
        );
      case 'add':
        return ('Import', 'offline', 'File · Note');
      case 'update':
        return ('v$kAppVersion', '', widget.settings.updateRepoName);
      case 'customize':
        return (
          '$_count',
          'cards',
          'Order · Icons'
        );
      case 'settings':
        return ('Local', 'vault', 'No sync');
      default:
        return ('Vault', '', 'Offline');
    }
  }

  Widget _dock() {
    final dark = widget.isDark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Container(
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: dark
              ? const Color(0xE61A1C21)
              : Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: dark ? KColors.darkBorder : const Color(0x14000000),
          ),
        ),
        child: Row(
          children: <Widget>[
            _dockButton(
              icon: Icons.folder_open_outlined,
              label: 'Docs',
              onTap: () {
                final docsItem = _visibleItems
                    .where((MenuItemModel m) => m.id == 'documents')
                    .toList();
                widget.onSelectMenuItem(
                  docsItem.isEmpty
                      ? const MenuItemModel(
                          id: 'documents',
                          label: 'Documents',
                          iconName: 'folder',
                          visible: true,
                          order: 0,
                        )
                      : docsItem.first,
                );
              },
            ),
            _dockButton(
              icon: Icons.search,
              label: 'Search',
              active: _isSearching,
              onTap: () => FocusScope.of(context).requestFocus(_searchFocusNode),
            ),
            _dockAdd(),
            _dockButton(
              icon: Icons.rotate_right,
              label: _isSearching ? 'Cards' : 'Cycle',
              disabled: !_isSearching && _count <= 1,
              onTap: () {
                if (_isSearching) {
                  setState(() {
                    _query = '';
                    _selectedTag = null;
                  });
                } else {
                  _circulateBy(1);
                }
              },
            ),
            _dockButton(
              icon: Icons.settings_outlined,
              label: 'Settings',
              onTap: widget.onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dockButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
    bool disabled = false,
  }) {
    final dark = widget.isDark;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: disabled ? null : onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 20,
              color: disabled
                  ? (dark ? Colors.white24 : Colors.black26)
                  : active
                      ? KColors.accent
                      : (dark
                          ? Colors.white.withValues(alpha: 0.65)
                          : const Color(0xFF555555)),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: disabled
                    ? (dark ? Colors.white24 : Colors.black26)
                    : (dark ? Colors.white.withValues(alpha: 0.65) : const Color(0xFF555555)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dockAdd() {
    final dark = widget.isDark;
    return Expanded(
      child: InkWell(
        onTap: () async {
          final choice = await showAppBottomSheet<String>(
            context: context,
            child: Column(
              children: <Widget>[
                _sheetAction(Icons.attach_file, 'Add file(s)', 'file'),
                _sheetAction(Icons.note_add_outlined, 'New note', 'note'),
                _sheetAction(Icons.create_new_folder_outlined, 'New folder', 'folder'),
              ],
            ),
          );
          if (choice == 'file') widget.onQuickAddFile();
          if (choice == 'note') widget.onQuickAddNote();
          if (choice == 'folder') widget.onQuickNewFolder();
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: dark ? Colors.white : KColors.ink,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.add,
                size: 20,
                color: dark ? KColors.ink : Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Add Doc',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: dark ? Colors.white : KColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetAction(IconData icon, String label, String value) {
    final dark = widget.isDark;
    return ListTile(
      leading: Icon(icon, size: 20, color: KColors.accent),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: dark ? Colors.white : KColors.ink,
        ),
      ),
      onTap: () => Navigator.pop(context, value),
    );
  }
}
