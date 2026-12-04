import 'dart:io';

import 'package:flutter/material.dart';

import '../models/stored_document.dart';
import '../services/document_store.dart';

/// Shows metadata plus an inline preview (image or text) when possible.
class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({super.key, required this.store, required this.doc});

  final DocumentStore store;
  final StoredDocument doc;

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  late Future<File> _fileFuture;

  @override
  void initState() {
    super.initState();
    _fileFuture = widget.store.fileFor(widget.doc);
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: FutureBuilder<File>(
        future: _fileFuture,
        builder: (BuildContext context, AsyncSnapshot<File> snapshot) {
          final file = snapshot.data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _MetadataCard(doc: doc),
              const SizedBox(height: 16),
              if (file == null)
                const Center(child: CircularProgressIndicator())
              else if (doc.isImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(file, fit: BoxFit.contain),
                )
              else if (doc.isText)
                _TextPreview(file: file)
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text('No inline preview for this file type.'),
                        const SizedBox(height: 8),
                        Text(
                          'Stored file: ${doc.storedFileName}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MetadataCard extends StatelessWidget {
  const _MetadataCard({required this.doc});

  final StoredDocument doc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(doc.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            _row('Original name', doc.originalName),
            _row('Type', doc.mimeType ?? (doc.extension.isEmpty ? 'unknown' : doc.extension)),
            _row('Size', _formatBytes(doc.sizeBytes)),
            _row('Added', doc.addedAt.toLocal().toString().split('.').first),
            _row('Updated', doc.updatedAt.toLocal().toString().split('.').first),
            if (doc.category != null && doc.category!.isNotEmpty)
              _row('Category', doc.category!),
            if (doc.tags.isNotEmpty) _row('Tags', doc.tags.join(', ')),
            if (doc.note != null && doc.note!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text('Note', style: theme.textTheme.labelLarge),
              Text(doc.note!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(width: 110, child: Text(label, style: const TextStyle(color: Colors.grey))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _TextPreview extends StatelessWidget {
  const _TextPreview({required this.file});

  final File file;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: file.readAsString(),
      builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Text('Could not read file as text: ${snapshot.error}');
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              snapshot.data ?? '',
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        );
      },
    );
  }
}
