import 'dart:io';

import 'package:flutter/services.dart';

/// Physical memory of the device, used to decide whether a large speech
/// model may be offered. Returns null when the platform does not report it
/// (callers then treat large models as unsupported).
abstract final class DeviceMemory {
  static const _channel = MethodChannel('voicemind/files');
  static int? _cached;

  static Future<int?> physicalMb() async {
    if (_cached != null) return _cached;
    int? mb;
    try {
      if (Platform.isAndroid || Platform.isLinux) {
        mb = parseMemInfo(await File('/proc/meminfo').readAsString());
      } else if (Platform.isIOS) {
        mb = await _channel.invokeMethod<int>('physicalMemoryMb');
      }
    } catch (_) {
      mb = null;
    }
    return _cached = mb;
  }

  /// Parses `MemTotal:  3809104 kB` from /proc/meminfo.
  static int? parseMemInfo(String meminfo) {
    final m = RegExp(
      r'^MemTotal:\s+(\d+)\s+kB',
      multiLine: true,
    ).firstMatch(meminfo);
    return m == null ? null : int.parse(m.group(1)!) ~/ 1024;
  }
}
