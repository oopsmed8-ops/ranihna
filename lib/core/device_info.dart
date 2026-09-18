import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';

class DeviceInfoHelper {
  static String _cached = '';

  static Future<String> get() async {
    if (_cached.isNotEmpty) return _cached;

    try {
      final plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await plugin.androidInfo;
        _cached = '${a.manufacturer} ${a.model} (Android ${a.version.release})';
      } else if (Platform.isIOS) {
        final i = await plugin.iosInfo;
        _cached = '${i.name} ${i.model} (iOS ${i.systemVersion})';
      } else {
        _cached = Platform.operatingSystem;
      }
    } catch (_) {
      _cached = 'Unknown Device';
    }
    return _cached;
  }
}