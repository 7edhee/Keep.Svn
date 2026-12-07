import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/stored_document.dart';
import '../services/document_store.dart';
import '../theme.dart';

class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({
    super.key,
    required this.store,
    required this.doc,
    this.folderName,
    required this.isDark,
  });

  final DocumentStore store;
  final StoredDocument doc;
  final String? folderName;
  final bool isDark;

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

  Future<void> _export(String path) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(path)],
          subject: widget.doc.title,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final dark = widget.isDark;
    final typeLabel = doc.mimeType ??
        (doc.extension.isEmpty ? 'unknown' : doc.extension);

    return Scaffold(
      body: Container(
        color: dark ? KColors.darkBg : KColors.bg,
        child: SafeArea(
          child: Column(
          children: <Widget>[
            SizedBox(
              height: 56,
              child: Row(
                children: <Widget>[
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      doc.title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: dark ? Colors.white : KColors.ink,
                      ),
                    ),
                  ),
                  FutureBuilder<File>(
                    future: _fileFuture,
                    builder: (BuildContext context, AsyncSnapshot<File> snap) {
                      return IconButton(
                        tooltip: 'Export',
                        icon: const Icon(Icons.download_outlined, size: 20),
                        onPressed: snap.hasData ? () => _export(snap.data!.path) : null,
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  _meta('File', doc.originalName),
                  _meta('Type', typeLabel),
                  _meta('Size', formatBytes(doc.sizeBytes)),
                  _meta('Added', formatTimestamp(doc.addedAt)),
                  if (widget.folderName != null && widget.folderName!.isNotEmpty)
                    _meta('Folder', widget.folderName!),
                  if (doc.category != null && doc.category!.isNotEmpty)
                    _meta('Category', doc.category!),
                  if (doc.tags.isNotEmpty) _meta('Tags', doc.tags.join(', ')),
                  if (doc.note != null && doc.note!.isNotEmpty)
                    _meta('Note', doc.note!),
                  const SizedBox(height: 20),
                  FutureBuilder<File>(
                    future: _fileFuture,
                    builder: (BuildContext context, AsyncSnapshot<File> snap) {
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (doc.isImage) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(
                            snap.data!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Text(
                              'Could not display image.',
                              style: TextStyle(
                                color: dark ? Colors.white54 : KColors.muted,
                              ),
                            ),
                          ),
                        );
                      }
                      if (doc.isText) {
                        return FutureBuilder<String>(
                          future: snap.data!.readAsString(),
                          builder: (BuildContext context,
                              AsyncSnapshot<String> text) {
                            if (!text.hasData) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: dark
                                    ? const Color(0xFF1A1C21)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: SelectableText(
                                text.data ?? '',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  height: 1.6,
                                ),
                              ),
                            );
                          },
                        );
                      }
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: <Widget>[
                              Text(
                                'No inline preview for this file type.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: dark ? Colors.white60 : const Color(0xFF666666),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                doc.storedFileName,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: dark ? Colors.white38 : const Color(0xFF999999),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _meta(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: widget.isDark
                    ? Colors.white.withValues(alpha: 0.45)
                    : const Color(0xFF737373),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: widget.isDark
                    ? Colors.white.withValues(alpha: 0.9)
                    : KColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
