import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Listens to `window.visualViewport` resize/scroll events on iOS Safari PWA
/// so Flutter sheets always know the real on-screen keyboard height.
class WebKeyboardInsetTracker extends ChangeNotifier {
  WebKeyboardInsetTracker() {
    _baselineHeight = web.window.innerHeight.toDouble();
    final vv = web.window.visualViewport;
    if (vv != null) {
      _listener = ((web.Event _) => _recompute()).toJS;
      vv.addEventListener('resize', _listener);
      vv.addEventListener('scroll', _listener);
    }
    _windowListener = ((web.Event _) => _recompute()).toJS;
    web.window.addEventListener('resize', _windowListener);
  }

  late double _baselineHeight;
  double _keyboardInset = 0.0;
  JSFunction? _listener;
  JSFunction? _windowListener;

  double get keyboardInset => _keyboardInset;

  void _recompute() {
    final innerH = web.window.innerHeight.toDouble();
    final vv = web.window.visualViewport;
    final vvH = vv?.height ?? innerH;
    if (vvH >= _baselineHeight) {
      _baselineHeight = vvH;
    } else if (innerH > _baselineHeight) {
      _baselineHeight = innerH;
    }

    final diff = math.max(innerH, _baselineHeight) - vvH;
    // Threshold > 100px avoids triggering on small Safari toolbar animations.
    final next = diff > 100 ? diff : 0.0;
    if ((next - _keyboardInset).abs() > 1.0) {
      _keyboardInset = next;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    final vv = web.window.visualViewport;
    if (vv != null && _listener != null) {
      vv.removeEventListener('resize', _listener);
      vv.removeEventListener('scroll', _listener);
    }
    if (_windowListener != null) {
      web.window.removeEventListener('resize', _windowListener);
    }
    super.dispose();
  }
}
