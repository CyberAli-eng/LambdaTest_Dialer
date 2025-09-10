import 'package:flutter/foundation.dart';

class AnalyticsService {
  static void logEvent(String eventName, {Map<String, dynamic>? params}) {
    if (kDebugMode) {
      print('📊 ANALYTICS: $eventName - ${params ?? {}}');
    }
  }

  static void logError(String error, StackTrace stackTrace, {String? context}) {
    if (kDebugMode) {
      print('❌ ERROR: $error');
      print('📝 CONTEXT: $context');
      print('🔍 STACKTRACE: $stackTrace');
    }
  }

  static void logPermissionRequested(String permission, bool granted) {
    logEvent('permission_$permission', params: {
      'granted': granted,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logCallStarted(String contactName, String phoneNumber) {
    logEvent('call_started', params: {
      'contact_name': contactName,
      'phone_number': phoneNumber,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logCallEnded(String contactName, String phoneNumber, int duration) {
    logEvent('call_ended', params: {
      'contact_name': contactName,
      'phone_number': phoneNumber,
      'duration_seconds': duration,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }
}