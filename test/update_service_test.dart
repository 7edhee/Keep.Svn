import 'package:flutter_test/flutter_test.dart';
import 'package:keepsvn/services/update_service.dart';

void main() {
  test('normalizeVersion strips v and build metadata', () {
    expect(normalizeVersion('v1.2.3'), '1.2.3');
    expect(normalizeVersion('V1.2.3+45'), '1.2.3');
  });

  test('compareVersions handles core versions and pre-releases', () {
    expect(compareVersions('1.0.0', '1.0.0'), 0);
    expect(compareVersions('1.0.1', '1.0.0'), greaterThan(0));
    expect(compareVersions('2.0.0', '1.9.9'), greaterThan(0));
    expect(compareVersions('1.0', '1.0.0'), 0);
    expect(compareVersions('1.0.0', '1.0.0-beta'), greaterThan(0));
    expect(compareVersions('1.0.0-beta', '1.0.0-alpha'), greaterThan(0));
    expect(compareVersions('1.0.0+100', '1.0.0+1'), 0);
  });

  test('app version matches the GitHub release tag', () {
    expect(compareVersions('v$kAppVersion', 'v1.2.0'), 0);
  });
}


