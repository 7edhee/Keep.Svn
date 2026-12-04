import 'package:flutter_test/flutter_test.dart';
import 'package:offline_personal_docs/services/update_service.dart';

void main() {
  group('normalizeVersion', () {
    test('strips leading v and build metadata', () {
      expect(normalizeVersion('v1.2.3'), '1.2.3');
      expect(normalizeVersion('V1.2.3'), '1.2.3');
      expect(normalizeVersion('1.2.3+45'), '1.2.3');
      expect(normalizeVersion(' 1.2.3 '), '1.2.3');
    });
  });

  group('compareVersions', () {
    test('equal versions', () {
      expect(compareVersions('1.0.0', '1.0.0'), 0);
      expect(compareVersions('v1.0.0', '1.0.0'), 0);
    });

    test('newer / older core versions', () {
      expect(compareVersions('1.0.1', '1.0.0'), greaterThan(0));
      expect(compareVersions('1.0.0', '1.0.1'), lessThan(0));
      expect(compareVersions('1.1.0', '1.0.9'), greaterThan(0));
      expect(compareVersions('2.0.0', '1.9.9'), greaterThan(0));
    });

    test('missing components treated as zero', () {
      expect(compareVersions('1.0', '1.0.0'), 0);
      expect(compareVersions('1.0.1', '1.0'), greaterThan(0));
    });

    test('pre-release sorts before release', () {
      expect(compareVersions('1.0.0', '1.0.0-beta'), greaterThan(0));
      expect(compareVersions('1.0.0-beta', '1.0.0'), lessThan(0));
      expect(compareVersions('1.0.0-beta', '1.0.0-alpha'), greaterThan(0));
    });

    test('build metadata ignored', () {
      expect(compareVersions('1.0.0+100', '1.0.0+1'), 0);
    });
  });
}
