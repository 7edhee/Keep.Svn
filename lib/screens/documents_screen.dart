import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/stored_document.dart';
import '../services/document_store.dart';
import 'document_viewer_screen.dart';

/// List, add, search, rename and delete stored documents.
class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({
    super.key,
    required this.store,
    this.autoAddOnStart = false,
  });

  final DocumentStore store;
  final bool autoAddOnStart;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  List<StoredDocument> _docs = <StoredDocument>[];
  List<StoredDocument> _filtered = <StoredDocument>[];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _reload().then((_) {
      if (widget.autoAddOnStart) _pickAndAdd();
    });
  }

  Future<void> _reload() async {
    final docs = await widget.store.list();
    if (!mounted) return;
    setState(() {
      _docs = docs;
      _applyFilter();
      _loading = false;
    });
  }

  void _applyFilter() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) {
      _filtered = _docs;
      return;
    }
    _filtered = _docs.where((StoredDocument d) {
      final inTitle = d.title.toLowerCase().contains(q);
      final inName = d.originalName.toLowerCase().contains(q);
      final inNote = (d.note ?? '').toLowerCase().contains(q);
      final inCategory = (d.category ?? '').toLowerCase().contains(q);
      final inTags = d.tags.any((String t) => t.toLowerCase().contains(q));
      return inTitle || inName || inNote || inCategory || inTags;
    }).toList();
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      _applyFilter();
    });
  }

  Future<void> _pickAndAdd() async {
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
        );
      }
      await _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add file: $e')),
      );
    }
  }

  Future<void> _addNote() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('New note'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
              autofocus: true,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: bodyCtrl,
              decoration: const InputDecoration(labelText: 'Content'),
              maxLines: 5,
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final title = titleCtrl.text.trim().isEmpty ? 'note' : titleCtrl.text.trim();
    await widget.store.addNote(title: title, content: bodyCtrl.text);
    await _reload();
  }

  Future<void> _showAddSheet() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: const Text('Add file(s)'),
              onTap: () => Navigator.pop(context, 'file'),
            ),
            ListTile(
              leading: const Icon(Icons.note_add),
              title: const Text('New note'),
              onTap: () => Navigator.pop(context, 'note'),
            ),
          ],
        ),
      ),
    );
    if (choice == 'file') await _pickAndAdd();
    if (choice == 'note') await _addNote();
  }

  Future<void> _rename(StoredDocument doc) async {
    final ctrl = TextEditingController(text: doc.title);
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final newTitle = ctrl.text.trim();
    if (newTitle.isEmpty) return;
    await widget.store.rename(doc.id, newTitle);
    await _reload();
  }

  Future<void> _editTags(StoredDocument doc) async {
    final ctrl = TextEditingController(text: doc.tags.join(', '));
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Tags'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'comma, separated, tags',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final tags = ctrl.text
        .split(',')
        .map((String t) => t.trim())
        .where((String t) => t.isNotEmpty)
        .toList();
    await widget.store.setTags(doc.id, tags);
    await _reload();
  }

  Future<void> _delete(StoredDocument doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text(
          '"${doc.title}" will be permanently removed from this device.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.delete(doc.id);
    await _reload();
  }

  Future<void> _open(StoredDocument doc) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DocumentViewerScreen(store: widget.store, doc: doc),
      ),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Documents')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _onQueryChanged,
              decoration: InputDecoration(
                hintText: 'Search documents',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Text(
                          _docs.isEmpty
                              ? 'No documents yet. Tap "Add" to store a file.'
                              : 'No matches.',
                        ),
                      )
                    : ListView.separated(
                        itemCount: _filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (BuildContext context, int index) {
                          final doc = _filtered[index];
                          return ListTile(
                            leading: Icon(_iconFor(doc)),
                            title: Text(doc.title),
                            subtitle: Text(
                              _subtitle(doc),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => _open(doc),
                            trailing: PopupMenuButton<String>(
                              onSelected: (String action) {
                                switch (action) {
                                  case 'rename':
                                    _rename(doc);
                                    break;
                                  case 'tags':
                                    _editTags(doc);
                                    break;
                                  case 'delete':
                                    _delete(doc);
                                    break;
                                }
                              },
                              itemBuilder: (BuildContext context) =>
                                  const <PopupMenuEntry<String>>[
                                PopupMenuItem<String>(
                                  value: 'rename',
                                  child: Text('Rename'),
                                ),
                                PopupMenuItem<String>(
                                  value: 'tags',
                                  child: Text('Tags'),
                                ),
                                PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(StoredDocument doc) {
    if (doc.isImage) return Icons.image;
    if (doc.isText) return Icons.article;
    return Icons.insert_drive_file;
  }

  String _subtitle(StoredDocument doc) {
    final parts = <String>[
      _formatBytes(doc.sizeBytes),
      if (doc.tags.isNotEmpty) doc.tags.join(', '),
      if (doc.category != null && doc.category!.isNotEmpty) doc.category!,
    ];
    return parts.join(' • ');
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
