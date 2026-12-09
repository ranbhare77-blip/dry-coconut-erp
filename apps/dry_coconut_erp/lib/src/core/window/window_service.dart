import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

/// Configures the native Windows window before the first frame.
///
/// The runner already sets a sensible title and default size. window_manager
/// adds a minimum working size and centers the window on first launch.
abstract final class WindowService {
  static Future<void> initialize() async {
    if (kIsWeb || !Platform.isWindows) {
      return;
    }
    await windowManager.ensureInitialized();
    final options = WindowOptions(
      size: const Size(1360, 860),
      minimumSize: const Size(1024, 680),
      center: true,
      title: 'Dry Coconut ERP',
      titleBarStyle: TitleBarStyle.normal,
      backgroundColor: const Color(0xFFF6F5F1),
    );

    // The callback fires once Flutter has rendered its first frame. It must be
    // scheduled before runApp, so this future is intentionally not awaited.
    windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
}
