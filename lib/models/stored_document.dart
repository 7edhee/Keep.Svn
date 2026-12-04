/// Metadata for a single document stored in the local, offline vault.
class StoredDocument {
  StoredDocument({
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
  });

  /// Unique local id (also prefixes the on-disk file name).
  final String id;

  /// User-facing title (defaults to the original file name; editable).
  String title;

  /// Name of the file on disk inside the vault `files/` directory.
  final String storedFileName;

  /// Original file name as picked/imported by the user.
  final String originalName;

  /// Best-effort MIME type or `null` if unknown.
  final String? mimeType;

  /// Size in bytes of the stored copy.
  final int sizeBytes;

  final DateTime addedAt;
  DateTime updatedAt;

  /// Free-form tags for organizing documents.
  List<String> tags;

  /// Optional user note attached to the document.
  String? note;

  /// Optional user-defined category/folder name.
  String? category;

  /// Lower-case file extension (without dot), or empty string.
  String get extension {
    final name = originalName;
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  /// True when the stored file looks like an image.
  bool get isImage => const <String>{
        'png',
        'jpg',
        'jpeg',
        'gif',
        'webp',
        'bmp',
        'heic',
      }.contains(extension);

  /// True when the stored file looks like plain text we can render inline.
  bool get isText => const <String>{
        'txt',
        'md',
        'markdown',
        'json',
        'xml',
        'csv',
        'log',
        'html',
        'htm',
        'css',
        'js',
        'ts',
        'dart',
        'yaml',
        'yml',
        'ini',
        'cfg',
        'rtf',
      }.contains(extension);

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
    );
  }
}
