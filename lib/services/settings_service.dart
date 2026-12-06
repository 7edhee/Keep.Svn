import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/app_settings.dart';

/// Loads/saves [AppSettings] as JSON in app-private storage (offline).
class SettingsService {
  static const String _fileName = 'settings.json';

  Directory? _baseDir;

  Future<File> _file() async {
    final dir = _baseDir ??= await getApplicationSupportDirectory();
    return File(p.join(dir.path, _fileName));
  }

  Future<AppSettings> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return AppSettings.defaults();
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return AppSettings.defaults();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
      return AppSettings.defaults();
    } catch (_) {
      return AppSettings.defaults();
    }
  }

  Future<void> save(AppSettings settings) async {
    final file = await _file();
    final tmp = File('${file.path}.tmp');
    final data =
        const JsonEncoder.withIndent('  ').convert(settings.toJson());
    await tmp.writeAsString(data, flush: true);
    if (await file.exists()) await file.delete();
    await tmp.rename(file.path);
  }
}
