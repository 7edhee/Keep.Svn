import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Result of an update check against GitHub Releases.
class UpdateInfo {
  UpdateInfo({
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

class ReleaseAsset {
  ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
    required this.contentType,
  });

  final String name;
  final String downloadUrl;
  final int sizeBytes;
  final String? contentType;
}

/// Thrown when the update check cannot be completed.
class UpdateCheckException implements Exception {
  UpdateCheckException(this.message, {this.offline = false});

  final String message;

  /// True when the failure looks like a lack of internet connectivity.
  final bool offline;

  @override
  String toString() => message;
}

/// Checks a GitHub repository's "latest release" for a newer app version.
///
/// This is the ONLY part of the app that uses the internet. Everything else
/// works fully offline. Uses the public GitHub REST API (no token needed for
/// public repositories).
class UpdateService {
  UpdateService({http.Client? client, this.timeout = const Duration(seconds: 15)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const String _apiBase = 'https://api.github.com';

  /// [currentVersion] e.g. "1.0.0"; [owner]/[repo] identify the GitHub repo.
  Future<UpdateInfo> checkForUpdate({
    required String owner,
    required String repo,
    required String currentVersion,
  }) async {
    if (owner.trim().isEmpty || repo.trim().isEmpty) {
      throw UpdateCheckException(
        'No GitHub repository configured. Set the owner and repo name in '
        'Settings.',
      );
    }

    final uri = Uri.parse(
      '$_apiBase/repos/${Uri.encodeComponent(owner.trim())}/'
      '${Uri.encodeComponent(repo.trim())}/releases/latest',
    );

    http.Response response;
    try {
      response = await _client.get(
        uri,
        headers: <String, String>{
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent': 'offline-personal-docs-update-check',
        },
      ).timeout(timeout);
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
      // http package wraps some network failures in ClientException.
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
        'GitHub refused the request (rate limit or permissions). '
        'Try again later.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw UpdateCheckException(
        'GitHub returned HTTP ${response.statusCode}.',
      );
    }

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw UpdateCheckException('Could not parse GitHub response.');
    }

    final tag = (json['tag_name'] as String?) ?? '';
    final latestVersion = normalizeVersion(tag);
    final assetsRaw = (json['assets'] as List<dynamic>?) ?? const <dynamic>[];
    final assets = assetsRaw.whereType<Map<String, dynamic>>().map((a) {
      return ReleaseAsset(
        name: (a['name'] as String?) ?? '',
        downloadUrl: (a['browser_download_url'] as String?) ?? '',
        sizeBytes: (a['size'] as int?) ?? 0,
        contentType: a['content_type'] as String?,
      );
    }).toList();

    return UpdateInfo(
      currentVersion: normalizeVersion(currentVersion),
      latestVersion: latestVersion,
      updateAvailable:
          compareVersions(latestVersion, normalizeVersion(currentVersion)) > 0,
      releaseName: (json['name'] as String?) ?? tag,
      releaseNotes: (json['body'] as String?) ?? '',
      htmlUrl: (json['html_url'] as String?) ?? '',
      publishedAt: DateTime.tryParse((json['published_at'] as String?) ?? ''),
      assets: assets,
    );
  }

  void dispose() => _client.close();
}

/// Strip a leading `v`/`V`, build metadata (`+...`), and surrounding space.
String normalizeVersion(String version) {
  var v = version.trim();
  if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1);
  final plus = v.indexOf('+');
  if (plus >= 0) v = v.substring(0, plus);
  return v.trim();
}

/// Compare two semver-ish versions. Returns >0 if [a] is newer than [b],
/// <0 if older, 0 if equal. Non-numeric parts are compared lexically and
/// a pre-release (e.g. `1.0.0-beta`) sorts before its release `1.0.0`.
int compareVersions(String a, String b) {
  final pa = _VersionParts.parse(a);
  final pb = _VersionParts.parse(b);

  final core = _compareCore(pa.core, pb.core);
  if (core != 0) return core;

  // No pre-release beats having one (1.0.0 > 1.0.0-beta).
  if (pa.preRelease.isEmpty && pb.preRelease.isNotEmpty) return 1;
  if (pa.preRelease.isNotEmpty && pb.preRelease.isEmpty) return -1;
  return pa.preRelease.compareTo(pb.preRelease);
}

int _compareCore(List<int> a, List<int> b) {
  final len = a.length > b.length ? a.length : b.length;
  for (var i = 0; i < len; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

class _VersionParts {
  _VersionParts(this.core, this.preRelease);

  final List<int> core;
  final String preRelease;

  factory _VersionParts.parse(String version) {
    var v = normalizeVersion(version);
    var preRelease = '';
    final dash = v.indexOf('-');
    if (dash >= 0) {
      preRelease = v.substring(dash + 1);
      v = v.substring(0, dash);
    }
    final core = v
        .split('.')
        .map((String part) => int.tryParse(part.trim()) ?? 0)
        .toList();
    return _VersionParts(core, preRelease);
  }
}
