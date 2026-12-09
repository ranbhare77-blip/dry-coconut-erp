import 'package:flutter/foundation.dart';

/// Static application metadata shown in settings and the workspace panel.
abstract final class AppConfig {
  static const String appName = 'Dry Coconut ERP';
  static const String version = '1.1.0';
  static const String buildNumber = '11';
  static const String versionLabel = '$version ($buildNumber)';

  static String get platformLabel {
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }
}
