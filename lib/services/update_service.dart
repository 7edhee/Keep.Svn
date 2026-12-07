import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const String kAppVersion = '1.2.0';
const String kAppBuild = '1';

class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
  });

  final String name;
  final String downloadUrl;
  final int sizeBytes;
}

class UpdateInfo {
  const UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.updateAvailable,
    required this.releaseName,
    required this.releaseNotes,
    required this.htmlUrl,
    required this.publishedAt,
    required this.assets,
  });

  final String currentVersion;
  final String latestVersion;
  final bool updateAvailable;
  final String releaseName;
  final String releaseNotes;
  final String htmlUrl;
  final DateTime? publishedAt;
  final List<ReleaseAsset> assets;
}

class UpdateCheckException implements Exception {
  UpdateCheckException(this.message, {this.offline = false});
  final String message;
  final bool offline;
  @override
  String toString() => message;
}

/// Checks GitHub Releases. This is the ONLY part of the app using the internet.
class UpdateService {
  UpdateService({http.Client? client, this.timeout = const Duration(seconds: 15)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  Future<UpdateInfo> checkForUpdate({
    required String owner,
    required String repo,
    required String currentVersion,
  }) async {
    if (owner.trim().isEmpty || repo.trim().isEmpty) {
      throw UpdateCheckException(
        'No GitHub repository configured. Set the owner and repo name in Settings.',
      );
    }
    final uri = Uri.parse(
      'https://api.github.com/repos/${Uri.encodeComponent(owner.trim())}/'
      '${Uri.encodeComponent(repo.trim())}/releases/latest',
    );

    late http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: <String, String>{
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
              'User-Agent': 'keepsvn-update-check',
            },
          )
          .timeout(timeout);
    } on SocketException catch (e) {
      throw UpdateCheckException(
        'Could not reach GitHub. Are you online? (${e.message})',
        offline: true,
      );
    } on HttpException catch (e) {
      throw UpdateCheckException(
        'Network error while contacting GitHub. (${e.message})',
        offline: true,
      );
    } on TimeoutException {
      throw UpdateCheckException(
        'Timed out contacting GitHub. Are you online?',
        offline: true,
      );
    } catch (e) {
      final msg = e.toString();
      final looksOffline = msg.contains('SocketException') ||
          msg.contains('Failed host lookup') ||
          msg.contains('Connection') ||
          msg.contains('network');
      throw UpdateCheckException(
        'Could not reach GitHub. ${looksOffline ? 'Are you online? ' : ''}($msg)',
        offline: looksOffline,
      );
    }

    if (response.statusCode == 404) {
      throw UpdateCheckException(
        'No releases found for $owner/$repo (or the repository is private).',
      );
    }
    if (response.statusCode == 403) {
      throw UpdateCheckException(
        'GitHub refused the request (rate limit or permissions). Try again later.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw UpdateCheckException('GitHub returned HTTP ${response.statusCode}.');
    }

    late Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw UpdateCheckException('Could not parse GitHub response.');
    }

    final tag = (json['tag_name'] as String?) ?? '';
    final latest = normalizeVersion(tag);
    final rawAssets = (json['assets'] as List<dynamic>?) ?? const <dynamic>[];
    final assets = rawAssets.whereType<Map<String, dynamic>>().map((a) {
      return ReleaseAsset(
        name: (a['name'] as String?) ?? '',
        downloadUrl: (a['browser_download_url'] as String?) ?? '',
        sizeBytes: (a['size'] as int?) ?? 0,
      );
    }).toList();

    return UpdateInfo(
      currentVersion: normalizeVersion(currentVersion),
      latestVersion: latest,
      updateAvailable:
          compareVersions(latest, normalizeVersion(currentVersion)) > 0,
      releaseName: (json['name'] as String?) ?? tag,
      releaseNotes: (json['body'] as String?) ?? '',
      htmlUrl: (json['html_url'] as String?) ?? '',
      publishedAt: DateTime.tryParse((json['published_at'] as String?) ?? ''),
      assets: assets,
    );
  }

  void dispose() => _client.close();
}

String normalizeVersion(String version) {
  var v = version.trim();
  if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1);
  final plus = v.indexOf('+');
  if (plus >= 0) v = v.substring(0, plus);
  return v.trim();
}

int compareVersions(String a, String b) {
  final pa = _parse(a);
  final pb = _parse(b);
  final len = pa.$1.length > pb.$1.length ? pa.$1.length : pb.$1.length;
  for (var i = 0; i < len; i++) {
    final x = i < pa.$1.length ? pa.$1[i] : 0;
    final y = i < pb.$1.length ? pb.$1[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  if (pa.$2.isEmpty && pb.$2.isNotEmpty) return 1;
  if (pa.$2.isNotEmpty && pb.$2.isEmpty) return -1;
  return pa.$2.compareTo(pb.$2);
}

(List<int>, String) _parse(String version) {
  var v = normalizeVersion(version);
  var pre = '';
  final dash = v.indexOf('-');
  if (dash >= 0) {
    pre = v.substring(dash + 1);
    v = v.substring(0, dash);
  }
  final core = v
      .split('.')
      .map((String part) => int.tryParse(part.trim()) ?? 0)
      .toList();
  return (core, pre);
}

