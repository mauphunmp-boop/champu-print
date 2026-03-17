// lib/services/accessibility_service.dart
// Flutter side bridge cho Android Accessibility Service
import 'package:flutter/services.dart';

class AccessibilityBridge {
  static const _methodChannel = MethodChannel('com.champu.print/accessibility');
  static const _eventChannel = EventChannel('com.champu.print/order_events');

  /// Kiểm tra Accessibility Service có đang bật không
  static Future<bool> isEnabled() async {
    try {
      return await _methodChannel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Mở cài đặt Accessibility
  static Future<void> openSettings() async {
    await _methodChannel.invokeMethod('openAccessibilitySettings');
  }

  /// Kiểm tra quyền overlay
  static Future<bool> hasOverlayPermission() async {
    try {
      return await _methodChannel.invokeMethod<bool>('isOverlayPermissionGranted') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Yêu cầu quyền overlay
  static Future<void> requestOverlayPermission() async {
    await _methodChannel.invokeMethod('requestOverlayPermission');
  }

  /// Stream các đơn hàng detect được từ accessibility
  static Stream<OrderDetectedEvent> get orderStream {
    return _eventChannel.receiveBroadcastStream().map((data) {
      final map = Map<String, dynamic>.from(data as Map);
      return OrderDetectedEvent(
        rawText: map['rawText'] as String,
        sourceApp: map['sourceApp'] as String,
        timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      );
    });
  }
}

class OrderDetectedEvent {
  final String rawText;
  final String sourceApp;
  final DateTime timestamp;

  OrderDetectedEvent({
    required this.rawText,
    required this.sourceApp,
    required this.timestamp,
  });
}
