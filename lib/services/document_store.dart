import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/stored_document.dart';

/// Offline, app-private document vault with folders.
///
/// Files: `<appSupport>/keepsvn_vault/files/`
/// Index: `<appSupport>/keepsvn_vault/index.json`
class DocumentStore {
  DocumentStore({Random? random}) : _random = random ?? Random();

  final Random _random;
  Directory? _vaultDir;
  Directory? _filesDir;

  Future<Directory> _vault() async {
    if (_vaultDir != null) return _vaultDir!;
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'keepsvn_vault'));
    if (!await dir.exists()) {
      // Migrate data from the pre-rename vault directory.
      final legacy = Directory(p.join(base.path, 'keep_svn_vault'));
      if (await legacy.exists()) {
        await legacy.rename(dir.path);
      }
    }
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

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(0x7fffffff)}';

  static String _sanitize(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    final trimmed = cleaned.replaceAll(RegExp(r'^_+|_+$'), '');
    return trimmed.isEmpty ? 'file' : trimmed;
  }

  Future<_Index> _readIndex() async {
    try {
      final file = await _indexFile();
      if (!await file.exists()) return _Index.empty();
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return _Index.empty();
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        // Migration from the earlier flat index format.
        return _Index(
          documents: decoded
              .whereType<Map<String, dynamic>>()
              .map(StoredDocument.fromJson)
              .toList(),
          folders: const <DocumentFolder>[],
        );
      }
      if (decoded is Map<String, dynamic>) {
        final docs = (decoded['documents'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .map(StoredDocument.fromJson)
                .toList() ??
            <StoredDocument>[];
        final folders = (decoded['folders'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .map(DocumentFolder.fromJson)
                .toList() ??
            <DocumentFolder>[];
        return _Index(documents: docs, folders: folders);
      }
      return _Index.empty();
    } catch (_) {
      return _Index.empty();
    }
  }

  Future<void> _writeIndex(_Index index) async {
    final file = await _indexFile();
    final tmp = File('${file.path}.tmp');
    final data = const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'documents': index.documents
          .map((StoredDocument d) => d.toJson())
          .toList(),
      'folders': index.folders.map((DocumentFolder f) => f.toJson()).toList(),
    });
    await tmp.writeAsString(data, flush: true);
    if (await file.exists()) await file.delete();
    await tmp.rename(file.path);
  }

  Future<List<StoredDocument>> list() async {
    final docs = (await _readIndex()).documents;
    docs.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return docs;
  }

  Future<List<DocumentFolder>> listFolders() async {
    final folders = (await _readIndex()).folders;
    folders.sort((a, b) => a.name.compareTo(b.name));
    return folders;
  }

  Future<DocumentFolder> createFolder(String name) async {
    final clean = name.trim().isEmpty ? 'Untitled' : name.trim();
    final now = DateTime.now();
    final folder = DocumentFolder(
      id: _newId(),
      name: clean,
      createdAt: now,
      updatedAt: now,
    );
    final index = await _readIndex();
    index.folders.add(folder);
    await _writeIndex(index);
    return folder;
  }

  Future<DocumentFolder?> renameFolder(String id, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return null;
    final index = await _readIndex();
    DocumentFolder? updated;
    for (var i = 0; i < index.folders.length; i++) {
      if (index.folders[i].id == id) {
        updated = DocumentFolder(
          id: id,
          name: clean,
          createdAt: index.folders[i].createdAt,
          updatedAt: DateTime.now(),
        );
        index.folders[i] = updated;
        break;
      }
    }
    if (updated != null) await _writeIndex(index);
    return updated;
  }

  /// Deletes a folder; documents inside it become unfiled (not deleted).
  Future<void> deleteFolder(String id) async {
    final index = await _readIndex();
    index.folders.removeWhere((DocumentFolder f) => f.id == id);
    index.documents = index.documents
        .map((StoredDocument d) =>
            d.folderId == id ? d.copyWith(clearFolder: true) : d)
        .toList();
    await _writeIndex(index);
  }

  Future<StoredDocument> addBytes({
    required String originalName,
    required List<int> bytes,
    String? mimeType,
    String? title,
    List<String> tags = const <String>[],
    String? note,
    String? category,
    String? folderId,
  }) async {
    final filesDir = await _files();
    final id = _newId();
    final storedName = '${id}__${_sanitize(originalName)}';
    final file = File(p.join(filesDir.path, storedName));
    await file.writeAsBytes(bytes, flush: true);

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
      folderId: folderId,
    );
    final index = await _readIndex();
    index.documents.add(doc);
    await _writeIndex(index);
    return doc;
  }

  Future<StoredDocument> addNote(
    String title,
    String content, [
    String? folderId,
  ]) {
    final safe = title.trim().isEmpty ? 'note' : title.trim();
    return addBytes(
      originalName: '${_sanitize(safe)}.txt',
      bytes: utf8.encode(content),
      mimeType: 'text/plain',
      title: safe,
      folderId: folderId,
    );
  }

  Future<File> fileFor(StoredDocument doc) async {
    final filesDir = await _files();
    return File(p.join(filesDir.path, doc.storedFileName));
  }

  Future<List<int>> readBytes(StoredDocument doc) async {
    return (await fileFor(doc)).readAsBytes();
  }

  Future<String> readText(StoredDocument doc) async {
    return (await fileFor(doc)).readAsString();
  }

  Future<StoredDocument?> _update(
    String id,
    StoredDocument Function(StoredDocument doc) mutate,
  ) async {
    final index = await _readIndex();
    StoredDocument? result;
    for (var i = 0; i < index.documents.length; i++) {
      if (index.documents[i].id == id) {
        final next = mutate(index.documents[i]).copyWith(
          updatedAt: DateTime.now(),
        );
        index.documents[i] = next;
        result = next;
        break;
      }
    }
    if (result != null) await _writeIndex(index);
    return result;
  }

  Future<StoredDocument?> rename(String id, String title) =>
      _update(id, (StoredDocument d) => d.copyWith(title: title));

  Future<StoredDocument?> setTags(String id, List<String> tags) =>
      _update(id, (StoredDocument d) => d.copyWith(tags: List<String>.from(tags)));

  Future<StoredDocument?> setNote(String id, String? note) => _update(
      id,
      (StoredDocument d) => note == null || note.trim().isEmpty
          ? d.copyWith(clearNote: true)
          : d.copyWith(note: note));

  Future<StoredDocument?> setCategory(String id, String? category) =>
      _update(id, (StoredDocument d) => category == null || category.trim().isEmpty
          ? d.copyWith(clearCategory: true)
          : d.copyWith(category: category));

  Future<StoredDocument?> setFolder(String id, String? folderId) =>
      _update(id, (StoredDocument d) => d.copyWith(
            folderId: folderId,
            clearFolder: folderId == null,
          ));

  Future<void> delete(String id) async {
    final index = await _readIndex();
    StoredDocument? removed;
    index.documents.removeWhere((StoredDocument d) {
      if (d.id == id) {
        removed = d;
        return true;
      }
      return false;
    });
    if (removed != null) {
      final file = await fileFor(removed!);
      if (await file.exists()) await file.delete();
    }
    await _writeIndex(index);
  }

  Future<void> clear() async {
    final index = await _readIndex();
    for (final d in index.documents) {
      final file = await fileFor(d);
      if (await file.exists()) await file.delete();
    }
    await _writeIndex(_Index.empty());
  }

  Future<int> totalBytes() async {
    final docs = await list();
    return docs.fold<int>(0, (sum, d) => sum + d.sizeBytes);
  }
}

class _Index {
  _Index({required this.documents, required this.folders});
  factory _Index.empty() => _Index(
        documents: <StoredDocument>[],
        folders: <DocumentFolder>[],
      );

  List<StoredDocument> documents;
  List<DocumentFolder> folders;
}
