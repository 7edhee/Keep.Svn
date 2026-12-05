import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/stored_document.dart';
import '../services/document_store.dart';
import '../theme.dart';
import '../widgets/app_dialog.dart';
import 'document_viewer_screen.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({
    super.key,
    required this.store,
    required this.isDark,
    this.autoAddMode,
    this.initialFolderId,
    required this.onBack,
    required this.onOpenDocument,
    required this.onVaultChanged,
    required this.onNotify,
  });

  final DocumentStore store;
  final bool isDark;
  final String? autoAddMode;
  final String? initialFolderId;
  final VoidCallback onBack;
  final void Function(StoredDocument doc) onOpenDocument;
  final VoidCallback onVaultChanged;
  final void Function(String msg) onNotify;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _MoveChoice {
  const _MoveChoice({this.folderId, this.newFolderName});
  final String? folderId;
  final String? newFolderName;
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  List<StoredDocument> _docs = <StoredDocument>[];
  List<DocumentFolder> _folders = <DocumentFolder>[];
  String? _activeFolderId;
  bool _loading = true;
  String _query = '';
  String _activeCategory = 'All';
  bool _handledAutoAdd = false;

  @override
  void initState() {
    super.initState();
    _activeFolderId = widget.initialFolderId;
    _reload().then((_) {
      if (_handledAutoAdd || widget.autoAddMode == null) return;
      _handledAutoAdd = true;
      if (!mounted) return;
      switch (widget.autoAddMode) {
        case 'note':
          _newNote();
          break;
        case 'file':
          _pickFiles();
          break;
        case 'folder':
          _newFolder();
          break;
        default:
          _showAddSheet();
      }
    });
  }

  Future<void> _reload() async {
    final docs = await widget.store.list();
    final folders = await widget.store.listFolders();
    if (!mounted) return;
    setState(() {
      _docs = docs;
      _folders = folders;
      _loading = false;
    });
  }

  Future<void> _changed() async {
    await _reload();
    widget.onVaultChanged();
  }

  Map<String, DocumentFolder> get _folderMap =>
      <String, DocumentFolder>{for (final f in _folders) f.id: f};

  DocumentFolder? get _currentFolder => _activeFolderId == null
      ? null
      : _folderMap[_activeFolderId];

  List<StoredDocument> get _scopedDocs {
    final q = _query.trim();
    if (_activeFolderId != null) {
      return _docs
          .where((StoredDocument d) => d.folderId == _activeFolderId)
          .toList();
    }
    if (q.isNotEmpty) return _docs;
    return _docs.where((StoredDocument d) => d.folderId == null).toList();
  }

  List<String> get _categories {
    final set = <String>{};
    for (final doc in _scopedDocs) {
      if (doc.category != null && doc.category!.trim().isNotEmpty) {
        set.add(doc.category!.trim());
      }
    }
    return <String>['All', ...set.toList()..sort()];
  }

  List<StoredDocument> get _filtered {
    final q = _query.trim().toLowerCase();
    return _scopedDocs.where((StoredDocument d) {
      if (_activeCategory != 'All' &&
          (d.category ?? '').trim() != _activeCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      final folderName = d.folderId != null
          ? (_folderMap[d.folderId]?.name ?? '').toLowerCase()
          : '';
      return d.title.toLowerCase().contains(q) ||
          d.originalName.toLowerCase().contains(q) ||
          (d.note ?? '').toLowerCase().contains(q) ||
          (d.category ?? '').toLowerCase().contains(q) ||
          d.tags.any((String t) => t.toLowerCase().contains(q)) ||
          folderName.contains(q);
    }).toList();
  }

  Future<void> _pickFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        withData: true,
        type: FileType.any,
      );
      if (result == null) return;
      for (final PlatformFile f in result.files) {
        List<int>? bytes = f.bytes;
        if (bytes == null && f.path != null) {
          bytes = await File(f.path!).readAsBytes();
        }
        if (bytes == null) continue;
        await widget.store.addBytes(
          originalName: f.name.isEmpty ? 'file' : f.name,
          bytes: bytes,
          mimeType: null,
          folderId: _activeFolderId,
        );
      }
      await _changed();
    } catch (e) {
      widget.onNotify('Could not add file: $e');
    }
  }

  Future<void> _newNote() async {
    final title = await showTextDialog(context, title: 'New note', hint: 'Title');
    if (title == null || !mounted) return;
    final body = await showTextDialog(
      context,
      title: 'Note content',
      hint: 'Content',
      multiline: true,
    );
    if (!mounted) return;
    await widget.store.addNote(title, body ?? '', _activeFolderId);
    await _changed();
  }

  Future<void> _newFolder() async {
    final name = await showTextDialog(context, title: 'New folder', hint: 'Folder name');
    if (name == null || name.trim().isEmpty) return;
    await widget.store.createFolder(name);
    await _changed();
  }

  Future<void> _showAddSheet() async {
    final dark = widget.isDark;
    final choice = await showAppBottomSheet<String>(
      context: context,
      child: Column(
        children: <Widget>[
          ListTile(
            leading: Icon(Icons.attach_file, color: KColors.accent),
            title: Text('Add file(s)',
                style: TextStyle(color: dark ? Colors.white : KColors.ink)),
            onTap: () => Navigator.pop(context, 'file'),
          ),
          ListTile(
            leading: Icon(Icons.note_add_outlined, color: KColors.accent),
            title: Text('New note',
                style: TextStyle(color: dark ? Colors.white : KColors.ink)),
            onTap: () => Navigator.pop(context, 'note'),
          ),
          if (_activeFolderId == null)
            ListTile(
              leading: Icon(Icons.create_new_folder_outlined, color: KColors.accent),
              title: Text('New folder',
                  style: TextStyle(color: dark ? Colors.white : KColors.ink)),
              onTap: () => Navigator.pop(context, 'folder'),
            ),
        ],
      ),
    );
    if (choice == 'file') _pickFiles();
    if (choice == 'note') _newNote();
    if (choice == 'folder') _newFolder();
  }

  Future<void> _renameFolder(DocumentFolder folder) async {
    final name = await showTextDialog(
      context,
      title: 'Rename folder',
      value: folder.name,
    );
    if (name == null || name.trim().isEmpty) return;
    await widget.store.renameFolder(folder.id, name);
    await _changed();
  }

  Future<void> _deleteFolder(DocumentFolder folder) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete folder?',
      message: '"${folder.name}" will be removed. Documents inside will be kept as unfiled.',
    );
    if (!ok) return;
    if (_activeFolderId == folder.id) _activeFolderId = null;
    await widget.store.deleteFolder(folder.id);
    await _changed();
  }

  Future<void> _actionsForDoc(StoredDocument doc) async {
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        MediaQuery.of(context).size.width - 60,
        200,
        8,
        0,
      ),
      color: widget.isDark ? const Color(0xFF1A1C21) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      items: const <PopupMenuEntry<String>>[
        PopupMenuItem<String>(value: 'move', child: Text('Move to folder')),
        PopupMenuItem<String>(value: 'rename', child: Text('Rename')),
        PopupMenuItem<String>(value: 'tags', child: Text('Tags')),
        PopupMenuItem<String>(value: 'category', child: Text('Category')),
        PopupMenuItem<String>(value: 'note', child: Text('Note')),
        PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'move':
        await _moveDoc(doc);
        break;
      case 'rename':
        final v = await showTextDialog(context, title: 'Rename', value: doc.title);
        if (v != null && v.trim().isNotEmpty) {
          await widget.store.rename(doc.id, v.trim());
          await _changed();
        }
        break;
      case 'tags':
        final v = await showTextDialog(
          context,
          title: 'Tags',
          value: doc.tags.join(', '),
          hint: 'comma, separated, tags',
        );
        if (v != null) {
          await widget.store.setTags(
            doc.id,
            v.split(',').map((String s) => s.trim()).where((String s) => s.isNotEmpty).toList(),
          );
          await _changed();
        }
        break;
      case 'category':
        final v = await showTextDialog(
          context,
          title: 'Category',
          value: doc.category ?? '',
          hint: 'e.g. Taxes, Medical',
        );
        if (v != null) {
          await widget.store.setCategory(doc.id, v);
          await _changed();
        }
        break;
      case 'note':
        final v = await showTextDialog(
          context,
          title: 'Note',
          value: doc.note ?? '',
          multiline: true,
        );
        if (v != null) {
          await widget.store.setNote(doc.id, v);
          await _changed();
        }
        break;
      case 'delete':
        final ok = await showConfirmDialog(
          context,
          title: 'Delete document?',
          message: '"${doc.title}" will be permanently removed.',
        );
        if (ok) {
          await widget.store.delete(doc.id);
          await _changed();
        }
        break;
    }
  }

  Future<void> _moveDoc(StoredDocument doc) async {
    final choice = await showAppDialog<_MoveChoice>(
      context: context,
      title: 'Move to folder',
      content: StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          final newCtrl = TextEditingController();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 208),
                child: ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    ListTile(
                      dense: true,
                      title: const Text('Unfiled (Root)'),
                      trailing: doc.folderId == null
                          ? const Icon(Icons.check, color: KColors.accent)
                          : null,
                      onTap: () => Navigator.pop(
                        context,
                        const _MoveChoice(folderId: null),
                      ),
                    ),
                    ..._folders.map(
                      (DocumentFolder f) => ListTile(
                        dense: true,
                        title: Text(f.name),
                        trailing: doc.folderId == f.id
                            ? const Icon(Icons.check, color: KColors.accent)
                            : null,
                        onTap: () => Navigator.pop(
                          context,
                          _MoveChoice(folderId: f.id),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: newCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Or create new folder…',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      final name = newCtrl.text.trim();
                      if (name.isEmpty) return;
                      Navigator.pop(
                        context,
                        _MoveChoice(newFolderName: name),
                      );
                    },
                    child: const Text('Create'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    if (choice == null) return;
    if (choice.newFolderName != null) {
      final folder = await widget.store.createFolder(choice.newFolderName!);
      await widget.store.setFolder(doc.id, folder.id);
    } else {
      await widget.store.setFolder(doc.id, choice.folderId);
    }
    await _changed();
  }

  Future<void> _open(StoredDocument doc) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DocumentViewerScreen(
          store: widget.store,
          doc: doc,
          folderName: doc.folderId != null
              ? _folderMap[doc.folderId]?.name
              : null,
          isDark: widget.isDark,
        ),
      ),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.isDark;
    final categories = _categories;
    if (!categories.contains(_activeCategory)) _activeCategory = 'All';
    final showFolders =
        _activeFolderId == null && _query.trim().isEmpty && _folders.isNotEmpty;

    return Scaffold(
      body: Container(
        color: dark ? KColors.darkBg : KColors.bg,
        child: Column(
          children: <Widget>[
            SizedBox(
              height: 56,
              child: Row(
                children: <Widget>[
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      if (_activeFolderId != null) {
                        setState(() {
                          _activeFolderId = null;
                          _query = '';
                        });
                      } else {
                        widget.onBack();
                      }
                    },
                  ),
                  Expanded(
                    child: Text(
                      _currentFolder?.name ?? 'Documents',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: dark ? Colors.white : KColors.ink,
                      ),
                    ),
                  ),
                  if (_activeFolderId == null)
                    IconButton(
                      icon: const Icon(Icons.create_new_folder_outlined, size: 20),
                      onPressed: _newFolder,
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Text(
                      '${_activeFolderId != null ? _scopedDocs.length : _docs.length}',
                      style: TextStyle(
                        fontSize: 12,
                        color: dark ? Colors.white54 : KColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: <Widget>[
                  TextField(
                    onChanged: (String v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: _currentFolder != null
                          ? 'Search in ${_currentFolder!.name}'
                          : 'Search',
                      filled: true,
                      fillColor: dark ? const Color(0xFF1A1C21) : Colors.white,
                      prefixIcon: Icon(Icons.search,
                          size: 18, color: dark ? Colors.white54 : const Color(0xFF8A8A8F)),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () => setState(() => _query = ''),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  if (categories.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (BuildContext context, int i) {
                            final cat = categories[i];
                            final selected = cat == _activeCategory;
                            return Align(
                              child: InkWell(
                                onTap: () => setState(() => _activeCategory = cat),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? (dark ? Colors.white : KColors.ink)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    cat,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: selected
                                          ? (dark ? KColors.ink : Colors.white)
                                          : (dark ? Colors.white60 : const Color(0xFF666666)),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Center(child: CircularProgressIndicator())
                  else ...<Widget>[
                    if (showFolders) ...<Widget>[
                      _sectionHeader('Folders', '${_folders.length}'),
                      ..._folders.map((DocumentFolder folder) {
                        final count = _docs
                            .where((StoredDocument d) => d.folderId == folder.id)
                            .length;
                        final bytes = _docs
                            .where((StoredDocument d) => d.folderId == folder.id)
                            .fold<int>(0, (sum, d) => sum + d.sizeBytes);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: dark ? Colors.white10 : const Color(0xFFE3E1DB),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.folder_outlined,
                                size: 18, color: dark ? Colors.white : KColors.ink),
                          ),
                          title: Text(
                            folder.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: dark ? Colors.white : KColors.ink,
                            ),
                          ),
                          subtitle: Text(
                            '$count ${count == 1 ? 'doc' : 'docs'} · ${formatBytes(bytes)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: dark ? Colors.white54 : KColors.muted,
                            ),
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, size: 18),
                            color: dark ? const Color(0xFF1A1C21) : Colors.white,
                            onSelected: (String action) {
                              if (action == 'rename') _renameFolder(folder);
                              if (action == 'delete') _deleteFolder(folder);
                            },
                            itemBuilder: (BuildContext context) =>
                                const <PopupMenuEntry<String>>[
                              PopupMenuItem<String>(value: 'rename', child: Text('Rename')),
                              PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                          onTap: () => setState(() {
                            _query = '';
                            _activeFolderId = folder.id;
                          }),
                        );
                      }),
                      const SizedBox(height: 12),
                      _sectionHeader('Unfiled', '${_filtered.length}'),
                    ],
                    if (_filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text(
                            _activeFolderId != null
                                ? 'Folder is empty. Tap + to add.'
                                : _docs.isEmpty && _folders.isEmpty
                                    ? 'No documents yet. Tap + to add.'
                                    : _query.isNotEmpty
                                        ? 'No matches.'
                                        : 'No unfiled documents.',
                            style: TextStyle(
                              fontSize: 12,
                              color: dark ? Colors.white54 : KColors.muted,
                            ),
                          ),
                        ),
                      )
                    else
                      Column(
                        children: _filtered.map((StoredDocument doc) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: dark ? Colors.white10 : const Color(0xFFEAE9E4),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                doc.isImage
                                    ? Icons.image_outlined
                                    : doc.isText
                                        ? Icons.article_outlined
                                        : Icons.insert_drive_file_outlined,
                                size: 18,
                                color: doc.isImage
                                    ? KColors.accent
                                    : (dark ? Colors.white : KColors.ink),
                              ),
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
                                if (_activeFolderId == null && doc.folderId != null)
                                  _folderMap[doc.folderId]?.name ?? '',
                                ...doc.tags,
                                if (doc.category != null) doc.category!,
                              ].where((String s) => s.isNotEmpty).join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                color: dark ? Colors.white54 : KColors.muted,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.more_vert, size: 18),
                              onPressed: () => _actionsForDoc(doc),
                            ),
                            onTap: () => _open(doc),
                          );
                        }).toList(),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddSheet,
        backgroundColor: dark ? Colors.white : KColors.ink,
        foregroundColor: dark ? KColors.ink : Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _sectionHeader(String title, String count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: widget.isDark ? Colors.white54 : KColors.muted,
            ),
          ),
          Text(
            count,
            style: TextStyle(
              fontSize: 12,
              color: widget.isDark ? Colors.white54 : KColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
