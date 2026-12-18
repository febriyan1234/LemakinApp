// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;

class FullscreenHelper {
  FullscreenHelper._();

  static bool get isFullscreen {
    try {
      return html.document.fullscreenElement != null;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> toggleFullscreen() async {
    try {
      if (isFullscreen) {
        html.document.exitFullscreen();
        return false;
      } else {
        html.document.documentElement?.requestFullscreen();
        return true;
      }
    } catch (_) {
      return isFullscreen;
    }
  }
}
