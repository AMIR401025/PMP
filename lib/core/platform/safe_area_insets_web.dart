import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

/// Hardware safe-area insets resolved from the host environment.
class PlatformSafeAreaInsets {
  const PlatformSafeAreaInsets({this.top = 0, this.bottom = 0});

  final double top;
  final double bottom;
}

/// Reads CSS `env(safe-area-inset-top/bottom)` on Web/PWA and applies a safe
/// 34px Home Indicator fallback on notched iPhones in standalone PWA mode when
/// WebKit reports 0px.
PlatformSafeAreaInsets readPlatformSafeAreaInsets() {
  final root = web.document.documentElement;
  if (root == null) return const PlatformSafeAreaInsets();

  final style = web.window.getComputedStyle(root);
  final top = _parsePx(style.getPropertyValue('--pmp-sat'));
  var bottom = _parsePx(style.getPropertyValue('--pmp-sab'));

  if (bottom <= 0 && _isNotchedIosStandalone()) {
    final isLandscape = web.window.innerWidth > web.window.innerHeight;
    bottom = isLandscape ? 14.0 : 22.0;
  }

  return PlatformSafeAreaInsets(top: top, bottom: bottom);
}

double _parsePx(String raw) {
  final cleaned = raw.trim().replaceAll('px', '');
  return double.tryParse(cleaned) ?? 0.0;
}

bool _isNotchedIosStandalone() {
  final ua = web.window.navigator.userAgent;
  final touchPoints = web.window.navigator.maxTouchPoints;
  final isIos = ua.contains('iPhone') ||
      ua.contains('iPad') ||
      ua.contains('iPod') ||
      (ua.contains('Macintosh') && touchPoints > 1);
  if (!isIos) return false;

  final mediaStandalone =
      web.window.matchMedia('(display-mode: standalone)').matches;
  final navStandalone =
      (web.window.navigator as JSObject).getProperty('standalone'.toJS) == true.toJS;
  if (!mediaStandalone && !navStandalone) return false;

  final longestSide = math.max(web.window.screen.width, web.window.screen.height);
  final longestViewport = math.max(web.window.innerWidth, web.window.innerHeight);
  return longestSide >= 812 || longestViewport >= 750;
}
