import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_settings.dart';
import '../models/stored_document.dart';
import '../services/update_service.dart';
import '../theme.dart';

class UpdateScreen extends StatefulWidget {
  const UpdateScreen({
    super.key,
    required this.settings,
    required this.isDark,
    required this.onBack,
  });

  final AppSettings settings;
  final bool isDark;
  final VoidCallback onBack;

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  final UpdateService _service = UpdateService();
  bool _checking = false;
  UpdateInfo? _info;
  String? _error;
  bool _offline = false;

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _error = null;
      _info = null;
      _offline = false;
    });
    try {
      final info = await _service.checkForUpdate(
        owner: widget.settings.updateRepoOwner,
        repo: widget.settings.updateRepoName,
        currentVersion: kAppVersion,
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
      setState(() => _error = 'Unexpected error: $e');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _open(String url) async {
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
    final dark = widget.isDark;
    final repo =
        '${widget.settings.updateRepoOwner}/${widget.settings.updateRepoName}';
    return Scaffold(
      body: Container(
        color: dark ? KColors.darkBg : KColors.bg,
        child: SafeArea(
          child: Column(
          children: <Widget>[
            SizedBox(
              height: 56,
              child: Row(
                children: <Widget>[
                  IconButton(icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
                  Text(
                    'Update',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: dark ? Colors.white : KColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                children: <Widget>[
                  Text(
                    'App version',
                    style: TextStyle(
                      fontSize: 12,
                      color: dark ? Colors.white54 : KColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    kAppVersion,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: dark ? Colors.white : KColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'github.com/$repo',
                    style: TextStyle(
                      fontSize: 12,
                      color: dark ? Colors.white54 : KColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your documents are never uploaded. Only this check '
                    'contacts the internet.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: dark ? Colors.white54 : KColors.muted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: _checking ? null : _check,
                      style: FilledButton.styleFrom(
                        backgroundColor: dark ? Colors.white : KColors.ink,
                        foregroundColor: dark ? KColors.ink : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: _checking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Check for updates',
                              style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          _offline ? Icons.wifi_off : Icons.error_outline,
                          size: 16,
                          color: KColors.accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: KColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_info != null) ...<Widget>[
                    const SizedBox(height: 20),
                    Row(
                      children: <Widget>[
                        Icon(
                          _info!.updateAvailable
                              ? Icons.arrow_circle_up
                              : Icons.check_circle_outline,
                          color: _info!.updateAvailable
                              ? KColors.accent
                              : (dark ? Colors.white : KColors.ink),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _info!.updateAvailable
                                ? 'Update available: ${_info!.latestVersion}'
                                : 'You are on the latest version',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: dark ? Colors.white : KColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Current ${_info!.currentVersion} · Latest ${_info!.latestVersion}',
                      style: TextStyle(
                        fontSize: 12,
                        color: dark ? Colors.white54 : KColors.muted,
                      ),
                    ),
                    if (_info!.publishedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          formatTimestamp(_info!.publishedAt!),
                          style: TextStyle(
                            fontSize: 11,
                            color: dark ? Colors.white38 : const Color(0xFF8A8A8F),
                          ),
                        ),
                      ),
                    if (_info!.releaseNotes.trim().isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: dark ? const Color(0xFF1A1C21) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: dark
                                ? KColors.darkBorder
                                : const Color(0x14000000),
                          ),
                        ),
                        child: SelectableText(
                          _info!.releaseNotes,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            height: 1.6,
                          ),
                        ),
                      ),
                    if (_info!.htmlUrl.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: OutlinedButton.icon(
                          onPressed: () => _open(_info!.htmlUrl),
                          icon: const Icon(Icons.open_in_new, size: 14),
                          label: const Text('View on GitHub',
                              style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    if (_info!.assets.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      ..._info!.assets.map(
                        (ReleaseAsset asset) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.download_outlined, size: 18),
                          title: Text(
                            asset.name,
                            style: const TextStyle(fontSize: 12),
                          ),
                          subtitle: Text(formatBytes(asset.sizeBytes)),
                          onTap: asset.downloadUrl.isEmpty
                              ? null
                              : () => _open(asset.downloadUrl),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
