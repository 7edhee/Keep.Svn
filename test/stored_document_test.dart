import 'package:flutter_test/flutter_test.dart';
import 'package:offline_personal_docs/models/stored_document.dart';

void main() {
  StoredDocument sample({
    String name = 'report.PDF',
    List<String> tags = const <String>[],
  }) {
    final now = DateTime.utc(2026, 1, 2, 3, 4, 5);
    return StoredDocument(
      id: '1',
      title: name,
      storedFileName: '1__$name',
      originalName: name,
      mimeType: null,
      sizeBytes: 1234,
      addedAt: now,
      updatedAt: now,
      tags: tags,
    );
  }

  test('extension is lower-cased', () {
    expect(sample().extension, 'pdf');
  });

  test('type detection', () {
    expect(sample(name: 'photo.JPG').isImage, isTrue);
    expect(sample(name: 'notes.md').isText, isTrue);
    expect(sample(name: 'archive.zip').isImage, isFalse);
    expect(sample(name: 'archive.zip').isText, isFalse);
  });

  test('JSON round-trip', () {
    final doc = sample(tags: <String>['tax', '2026']);
    final restored = StoredDocument.fromJson(doc.toJson());
    expect(restored.id, doc.id);
    expect(restored.title, doc.title);
    expect(restored.originalName, doc.originalName);
    expect(restored.sizeBytes, doc.sizeBytes);
    expect(restored.tags, <String>['tax', '2026']);
    expect(restored.addedAt.toUtc(), doc.addedAt);
  });
}
