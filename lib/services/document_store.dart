import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/stored_document.dart';

/// Offline, app-private document vault.
///
/// Files are copied into `<appSupport>/vault/files/` and metadata is kept in
/// `<appSupport>/vault/index.json`. No network access is involved.
class DocumentStore {
  DocumentStore({Random? random}) : _random = random ?? Random();

  final Random _random;
  Directory? _vaultDir;
  Directory? _filesDir;

  Future<Directory> _vault() async {
    if (_vaultDir != null) return _vaultDir!;
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'vault'));
    await dir.create(recursive: true);
    _vaultDir = dir;
    return dir;
  }

  Future<Directory> _files() async {
    if (_filesDir != null) return _filesDir!;
    final vault = await _vault();
    final dir = Directory(p.join(vault.path, 'files'));
    await dir.create(recursive: true);
    _filesDir = dir;
    return dir;
  }

  Future<File> _indexFile() async {
    final vault = await _vault();
    return File(p.join(vault.path, 'index.json'));
  }

  String _newId() {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final rnd = _random.nextInt(0x7fffffff);
    return '${micros}_$rnd';
  }

  static String _sanitize(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    final trimmed = cleaned.replaceAll(RegExp(r'^_+|_+$'), '');
    return trimmed.isEmpty ? 'file' : trimmed;
  }

  /// Returns all documents, most recently added first.
  Future<List<StoredDocument>> list() async {
    try {
      final index = await _indexFile();
      if (!await index.exists()) return <StoredDocument>[];
      final raw = await index.readAsString();
      if (raw.trim().isEmpty) return <StoredDocument>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <StoredDocument>[];
      final docs = decoded
          .whereType<Map<String, dynamic>>()
          .map(StoredDocument.fromJson)
          .toList();
      docs.sort((StoredDocument a, StoredDocument b) =>
          b.addedAt.compareTo(a.addedAt));
      return docs;
    } catch (_) {
      return <StoredDocument>[];
    }
  }

  Future<void> _writeIndex(List<StoredDocument> docs) async {
    final index = await _indexFile();
    final tmp = File('${index.path}.tmp');
    final data = const JsonEncoder.withIndent('  ')
        .convert(docs.map((StoredDocument d) => d.toJson()).toList());
    await tmp.writeAsString(data, flush: true);
    if (await index.exists()) {
      await index.delete();
    }
    await tmp.rename(index.path);
  }

  /// Add a document by copying [bytes] into the vault.
  Future<StoredDocument> addBytes({
    required String originalName,
    required List<int> bytes,
    String? mimeType,
    String? title,
    List<String> tags = const <String>[],
    String? note,
    String? category,
  }) async {
    final filesDir = await _files();
    final id = _newId();
    final safeOriginal = _sanitize(originalName);
    final storedName = '${id}__$safeOriginal';
    final target = File(p.join(filesDir.path, storedName));
    await target.writeAsBytes(bytes, flush: true);

    final now = DateTime.now();
    final doc = StoredDocument(
      id: id,
      title: (title == null || title.trim().isEmpty) ? originalName : title,
      storedFileName: storedName,
      originalName: originalName,
      mimeType: mimeType,
      sizeBytes: bytes.length,
      addedAt: now,
      updatedAt: now,
      tags: List<String>.from(tags),
      note: note,
      category: category,
    );

    final docs = await list();
    docs.add(doc);
    await _writeIndex(docs);
    return doc;
  }

  /// Add a plain-text note as a `.txt` document.
  Future<StoredDocument> addNote({
    required String title,
    required String content,
  }) async {
    final safeTitle = title.trim().isEmpty ? 'note' : title.trim();
    final fileName = '${_sanitize(safeTitle)}.txt';
    return addBytes(
      originalName: fileName,
      bytes: utf8.encode(content),
      mimeType: 'text/plain',
      title: safeTitle,
    );
  }

  /// Returns the on-disk [File] for [doc].
  Future<File> fileFor(StoredDocument doc) async {
    final filesDir = await _files();
    return File(p.join(filesDir.path, doc.storedFileName));
  }

  Future<List<int>> readBytes(StoredDocument doc) async {
    final file = await fileFor(doc);
    return file.readAsBytes();
  }

  Future<String> readText(StoredDocument doc) async {
    final file = await fileFor(doc);
    return file.readAsString();
  }

  Future<StoredDocument?> _update(
    String id,
    void Function(StoredDocument doc) mutate,
  ) async {
    final docs = await list();
    StoredDocument? found;
    for (final StoredDocument d in docs) {
      if (d.id == id) {
        mutate(d);
        d.updatedAt = DateTime.now();
        found = d;
        break;
      }
    }
    if (found != null) await _writeIndex(docs);
    return found;
  }

  Future<StoredDocument?> rename(String id, String newTitle) =>
      _update(id, (StoredDocument d) => d.title = newTitle);

  Future<StoredDocument?> setTags(String id, List<String> tags) =>
      _update(id, (StoredDocument d) => d.tags = List<String>.from(tags));

  Future<StoredDocument?> setNote(String id, String? note) =>
      _update(id, (StoredDocument d) => d.note = note);

  Future<StoredDocument?> setCategory(String id, String? category) =>
      _update(id, (StoredDocument d) => d.category = category);

  Future<void> delete(String id) async {
    final docs = await list();
    StoredDocument? removed;
    docs.removeWhere((StoredDocument d) {
      if (d.id == id) {
        removed = d;
        return true;
      }
      return false;
    });
    if (removed != null) {
      final file = await fileFor(removed!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await _writeIndex(docs);
  }

  /// Delete every stored document.
  Future<void> clear() async {
    final docs = await list();
    for (final StoredDocument d in docs) {
      final file = await fileFor(d);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await _writeIndex(<StoredDocument>[]);
  }

  /// Total bytes used by stored files (metadata excluded).
  Future<int> totalBytes() async {
    final docs = await list();
    return docs.fold<int>(0, (int sum, StoredDocument d) => sum + d.sizeBytes);
  }
}
