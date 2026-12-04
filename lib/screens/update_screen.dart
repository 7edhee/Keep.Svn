import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_settings.dart';
import '../services/update_service.dart';

/// "Update" menu: the ONLY screen that uses the internet.
///
/// Checks GitHub Releases for a newer version of this app. The rest of the
/// app works fully offline; if you're offline this screen shows an error and
/// nothing else is affected.
class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  final UpdateService _service = UpdateService();

  String _currentVersion = '…';
  bool _checking = false;
  UpdateInfo? _info;
  String? _error;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _currentVersion = info.version);
    } catch (_) {
      if (!mounted) return;
      setState(() => _currentVersion = 'unknown');
    }
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _error = null;
      _info = null;
    });
    try {
      final info = await _service.checkForUpdate(
        owner: widget.settings.updateRepoOwner,
        repo: widget.settings.updateRepoName,
        currentVersion: _currentVersion,
      );
      if (!mounted) return;
      setState(() => _info = info);
    } on UpdateCheckException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _offline = e.offline;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unexpected error: $e';
        _offline = false;
      });
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = '${widget.settings.updateRepoOwner}/${widget.settings.updateRepoName}';
    return Scaffold(
      appBar: AppBar(title: const Text('Update')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('App version', style: TextStyle(color: Colors.grey)),
                  Text(
                    _currentVersion,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text('Release source: github.com/$repo'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.cloud_off),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Your documents are never uploaded. Only this update '
                      'check contacts the internet.',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _checking ? null : _check,
            icon: _checking
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.system_update),
            label: Text(_checking ? 'Checking…' : 'Check for updates'),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Card(
              color: Colors.red.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          _offline ? Icons.wifi_off : Icons.error_outline,
                          color: Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'The app keeps working offline; only this check needs '
                      'internet.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          if (_info != null) _resultCard(_info!),
        ],
      ),
    );
  }

  Widget _resultCard(UpdateInfo info) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  info.updateAvailable
                      ? Icons.arrow_circle_up
                      : Icons.check_circle,
                  color: info.updateAvailable ? Colors.orange : Colors.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    info.updateAvailable
                        ? 'Update available: ${info.latestVersion}'
                        : 'You are on the latest version',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Current: ${info.currentVersion}  •  Latest: ${info.latestVersion}'),
            if (info.releaseName.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(info.releaseName, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
            if (info.publishedAt != null)
              Text(
                'Published: ${info.publishedAt!.toLocal().toString().split('.').first}',
                style: const TextStyle(color: Colors.grey),
              ),
            if (info.releaseNotes.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              const Text('Release notes', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(info.releaseNotes),
              ),
            ],
            const SizedBox(height: 12),
            if (info.htmlUrl.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => _openUrl(info.htmlUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('View release on GitHub'),
              ),
            if (info.assets.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              const Text('Downloads', style: TextStyle(fontWeight: FontWeight.bold)),
              ...info.assets.map(
                (ReleaseAsset a) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.download),
                  title: Text(a.name),
                  subtitle: Text(_formatBytes(a.sizeBytes)),
                  onTap: a.downloadUrl.isEmpty ? null : () => _openUrl(a.downloadUrl),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
