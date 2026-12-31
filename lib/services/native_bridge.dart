import 'dart:io';
import 'package:flutter/services.dart';

class NativeBridge {
  static const _channel = MethodChannel('com.sketchchaos.app/native');

  static bool soundEnabled = true;
  static bool hapticsEnabled = true;

  static Future<String> getFilesDir() async {
    try {
      final path = await _channel.invokeMethod<String>('getFilesDir');
      if (path != null && path.isNotEmpty) return path;
    } catch (_) {}
    return Directory.systemTemp.path;
  }

  static Future<List<String>> getLocalIps() async {
    try {
      final res = await _channel.invokeMethod<List<dynamic>>('getLocalIps');
      if (res != null && res.isNotEmpty) {
        return res.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    try {
      final ips = <String>[];
      final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            if (addr.address.startsWith('192.168.') || addr.address.startsWith('10.')) {
              ips.insert(0, addr.address);
            } else {
              ips.add(addr.address);
            }
          }
        }
      }
      return ips;
    } catch (_) {
      return const [];
    }
  }

  static Future<bool> saveImage(Uint8List bytes, String fileName) async {
    try {
      final ok = await _channel.invokeMethod<bool>('saveImage', {
        'bytes': bytes,
        'fileName': fileName,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> shareImage(Uint8List bytes, String fileName, String text) async {
    try {
      final ok = await _channel.invokeMethod<bool>('shareImage', {
        'bytes': bytes,
        'fileName': fileName,
        'text': text,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> shareText(String text) async {
    try {
      await _channel.invokeMethod('shareText', {'text': text});
    } catch (_) {}
  }

  static void playSound(String sound) {
    if (!soundEnabled) return;
    _channel.invokeMethod('playSound', {'sound': sound}).catchError((_) {});
  }

  static void hapticLight() {
    if (!hapticsEnabled) return;
    HapticFeedback.lightImpact();
  }

  static void hapticMedium() {
    if (!hapticsEnabled) return;
    HapticFeedback.mediumImpact();
  }

  static void hapticHeavy() {
    if (!hapticsEnabled) return;
    HapticFeedback.heavyImpact();
  }

  static void hapticSelect() {
    if (!hapticsEnabled) return;
    HapticFeedback.selectionClick();
  }
}
