import 'package:flutter/services.dart';

/// Talks to the native launcher-icon switcher.
///
/// Android uses activity aliases; iOS uses alternate app icons.
class AppIconService {
  const AppIconService({this.channel = _defaultChannel});

  static const MethodChannel _defaultChannel =
      MethodChannel('com.keepsvn.keepsvn/app_icon');

  final MethodChannel channel;

  Future<String?> currentIcon() async {
    try {
      return await channel.invokeMethod<String>('currentIcon');
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Returns true when the native side accepted the change.
  Future<bool> setIcon(String key) async {
    try {
      final result = await channel.invokeMethod<bool>(
        'setIcon',
        <String, dynamic>{'key': key},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
