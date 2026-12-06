/// A user-created folder for organizing documents.
class DocumentFolder {
  const DocumentFolder({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory DocumentFolder.fromJson(Map<String, dynamic> json) {
    return DocumentFolder(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Metadata for a single document stored in the local, offline vault.
class StoredDocument {
  const StoredDocument({
    required this.id,
    required this.title,
    required this.storedFileName,
    required this.originalName,
    required this.mimeType,
    required this.sizeBytes,
    required this.addedAt,
    required this.updatedAt,
    this.tags = const <String>[],
    this.note,
    this.category,
    this.folderId,
  });

  final String id;
  final String title;
  final String storedFileName;
  final String originalName;
  final String? mimeType;
  final int sizeBytes;
  final DateTime addedAt;
  final DateTime updatedAt;
  final List<String> tags;
  final String? note;
  final String? category;
  final String? folderId;

  String get extension {
    final dot = originalName.lastIndexOf('.');
    if (dot <= 0 || dot == originalName.length - 1) return '';
    return originalName.substring(dot + 1).toLowerCase();
  }

  bool get isImage {
    const set = <String>{
      'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp', 'heic', 'svg'
    };
    if (set.contains(extension)) return true;
    return mimeType?.startsWith('image/') ?? false;
  }

  bool get isText {
    const set = <String>{
      'txt', 'md', 'markdown', 'json', 'xml', 'csv', 'log', 'html', 'htm',
      'css', 'js', 'ts', 'tsx', 'jsx', 'dart', 'yaml', 'yml', 'ini', 'cfg', 'rtf'
    };
    if (set.contains(extension)) return true;
    return mimeType?.startsWith('text/') ?? false;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'storedFileName': storedFileName,
        'originalName': originalName,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        'addedAt': addedAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'tags': tags,
        'note': note,
        'category': category,
        'folderId': folderId,
      };

  factory StoredDocument.fromJson(Map<String, dynamic> json) {
    return StoredDocument(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      storedFileName: (json['storedFileName'] as String?) ?? '',
      originalName: (json['originalName'] as String?) ?? '',
      mimeType: json['mimeType'] as String?,
      sizeBytes: (json['sizeBytes'] as int?) ?? 0,
      addedAt: DateTime.tryParse((json['addedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      tags: ((json['tags'] as List<dynamic>?) ?? const <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(),
      note: json['note'] as String?,
      category: json['category'] as String?,
      folderId: json['folderId'] as String?,
    );
  }

  StoredDocument copyWith({
    String? title,
    List<String>? tags,
    String? note,
    String? category,
    String? folderId,
    DateTime? updatedAt,
    bool clearFolder = false,
    bool clearNote = false,
    bool clearCategory = false,
  }) {
    return StoredDocument(
      id: id,
      title: title ?? this.title,
      storedFileName: storedFileName,
      originalName: originalName,
      mimeType: mimeType,
      sizeBytes: sizeBytes,
      addedAt: addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
      note: clearNote ? null : (note ?? this.note),
      category: clearCategory ? null : (category ?? this.category),
      folderId: clearFolder ? null : (folderId ?? this.folderId),
    );
  }
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}

String formatTimestamp(DateTime date) {
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}
