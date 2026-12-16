import 'package:flutter/services.dart';

/// Clean Dart wrapper over the Android native MethodChannel.
class OverlayBridge {
  static const MethodChannel _channel = MethodChannel(
    'com.yourscreenchibi/control',
  );

  static Future<bool> hasOverlayPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasOverlayPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestOverlayPermission() async {
    try {
      await _channel.invokeMethod<void>('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<bool> startOverlay() async {
    try {
      final result = await _channel.invokeMethod<bool>('startOverlay');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopOverlay() async {
    try {
      await _channel.invokeMethod<void>('stopOverlay');
    } catch (_) {}
  }

  static Future<bool> isOverlayRunning() async {
    try {
      final result = await _channel.invokeMethod<bool>('isOverlayRunning');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> hasHomeWatcherPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'hasHomeWatcherPermission',
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestHomeWatcherPermission() async {
    try {
      await _channel.invokeMethod<void>('requestHomeWatcherPermission');
    } catch (_) {}
  }

  static Future<void> goToHomeScreen() async {
    try {
      await _channel.invokeMethod<void>('goToHomeScreen');
    } catch (_) {}
  }

  static Future<void> setMusicMood(String moodKey) async {
    try {
      await _channel.invokeMethod<void>('setMusicMood', {'mood': moodKey});
    } catch (_) {}
  }

  static Future<void> setExpression(String expressionKey) async {
    try {
      await _channel.invokeMethod<void>('setExpression', {
        'expression': expressionKey,
      });
    } catch (_) {}
  }

  static Future<void> setActivityLevel(String levelKey) async {
    try {
      await _channel.invokeMethod<void>('setActivityLevel', {'level': levelKey});
    } catch (_) {}
  }

  static Future<void> setChibiScale(double scale) async {
    try {
      await _channel.invokeMethod<void>('setChibiScale', {'scale': scale});
    } catch (_) {}
  }

  static Future<void> setContextMode(String modeKey) async {
    try {
      await _channel.invokeMethod<void>('setContextMode', {'mode': modeKey});
    } catch (_) {}
  }

  static Future<void> triggerDemo(String action) async {
    try {
      await _channel.invokeMethod<void>('triggerDemo', {'action': action});
    } catch (_) {}
  }

  static Future<({int level, bool isCharging})> getBatteryStatus() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'getBatteryStatus',
      );
      return (
        level: (map?['level'] as num?)?.toInt() ?? 100,
        isCharging: (map?['isCharging'] as bool?) ?? false,
      );
    } catch (_) {
      return (level: 100, isCharging: false);
    }
  }
}
