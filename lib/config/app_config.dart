import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = String.fromEnvironment('APP_NAME', defaultValue: 'VoiceRead');
  static const String appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');
  static const String buildNumber = String.fromEnvironment('BUILD_NUMBER', defaultValue: '1');
  static const String environment = String.fromEnvironment('ENVIRONMENT', defaultValue: 'production');

  static const bool enableCloudTTS = bool.fromEnvironment('ENABLE_CLOUD_TTS', defaultValue: false);
  static const bool enableAnalytics = bool.fromEnvironment('ENABLE_ANALYTICS', defaultValue: true);
  static const bool enableCrashlytics = bool.fromEnvironment('ENABLE_CRASHLYTICS', defaultValue: true);
  static const bool enableOCR = bool.fromEnvironment('ENABLE_OCR', defaultValue: true);
  static const bool enableDebugTools = bool.fromEnvironment('ENABLE_DEBUG_TOOLS', defaultValue: false);

  static const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY', defaultValue: '');
  static const String firebaseAuthDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN', defaultValue: '');
  static const String firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: '');
  static const String firebaseStorageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET', defaultValue: '');
  static const String firebaseMessagingSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID', defaultValue: '');
  static const String firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID', defaultValue: '');
  static const String firebaseMeasurementId = String.fromEnvironment('FIREBASE_MEASUREMENT_ID', defaultValue: '');

  static const String googleCloudTTSApiKey = String.fromEnvironment('GOOGLE_CLOUD_TTS_API_KEY', defaultValue: '');
  static const String googleCloudVisionApiKey = String.fromEnvironment('GOOGLE_CLOUD_VISION_API_KEY', defaultValue: '');

  static bool get isProduction => environment == 'production';
  static bool get isDevelopment => environment == 'development';
  static bool get isStaging => environment == 'staging';

  static void printConfig() {
    if (enableDebugTools) {
      debugPrint('=== AppConfig ===');
      debugPrint('AppName: $appName');
      debugPrint('Version: $appVersion');
      debugPrint('Build: $buildNumber');
      debugPrint('Environment: $environment');
      debugPrint('EnableAnalytics: $enableAnalytics');
      debugPrint('EnableOCR: $enableOCR');
    }
  }
}