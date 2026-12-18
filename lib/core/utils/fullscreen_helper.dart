import 'package:flutter/services.dart';

class FullscreenHelper {
  FullscreenHelper._();

  static bool _isFullscreen = false;

  static bool get isFullscreen => _isFullscreen;

  static Future<bool> toggleFullscreen() async {
    try {
      if (_isFullscreen) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        _isFullscreen = false;
      } else {
        await SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.immersiveSticky,
        );
        _isFullscreen = true;
      }
    } catch (_) {}
    return _isFullscreen;
  }
}
