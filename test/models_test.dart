import 'package:flutter_test/flutter_test.dart';
import 'package:keepsvn/models/app_icon.dart';
import 'package:keepsvn/models/app_settings.dart';
import 'package:keepsvn/models/menu_item.dart';
import 'package:keepsvn/models/stored_document.dart';

void main() {
  test('default menu contains all customizable entries in order', () {
    final items = defaultMenuItems();
    expect(items.map((m) => m.id), containsAll(kCustomizableMenuIds));
    for (var i = 0; i < items.length; i++) {
      expect(items[i].order, i);
    }
  });

  test('app has more than ten launcher icon themes', () {
    expect(kAppIcons.length, greaterThan(10));
    expect(appIconByKey('ember').label, 'Ember');
    expect(appIconByKey('unknown').key, 'default');
  });

  test('settings defaults point at the real GitHub repo', () {
    final settings = AppSettings.defaults();
    expect(settings.updateRepoOwner, '7edhee');
    expect(settings.updateRepoName, 'Keep.Svn');
    expect(settings.theme, 'light');
    expect(settings.logoStyle, 'chrome');
    expect(settings.appIcon, 'default');
  });

  test('settings JSON round-trip preserves menu and theme', () {
    final original = AppSettings.defaults().copyWith(theme: 'dark');
    final restored = AppSettings.fromJson(original.toJson());
    expect(restored.theme, 'dark');
    expect(restored.menuItems.length, original.menuItems.length);
    expect(restored.updateRepoName, 'Keep.Svn');
    final withLogo = original.copyWith(logoStyle: 'monochrome');
    expect(AppSettings.fromJson(withLogo.toJson()).logoStyle, 'monochrome');
  });

  test('stored document type detection and JSON round-trip', () {
    final now = DateTime.utc(2026, 1, 2, 3, 4, 5);
    final doc = StoredDocument(
      id: '1',
      title: 'scan.JPG',
      storedFileName: '1__scan.JPG',
      originalName: 'scan.JPG',
      mimeType: null,
      sizeBytes: 42,
      addedAt: now,
      updatedAt: now,
      tags: const <String>['tax'],
    );
    expect(doc.isImage, isTrue);
    expect(doc.isText, isFalse);
    final restored = StoredDocument.fromJson(doc.toJson());
    expect(restored.id, '1');
    expect(restored.tags, <String>['tax']);
    expect(formatBytes(2048), '2.0 KB');
  });
}
