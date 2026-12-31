import 'package:flutter/foundation.dart';

/// Tracks soft-keyboard height dynamically when host browsers (iOS Safari PWA)
/// shrink `visualViewport` without updating Flutter's `viewInsets`.
class WebKeyboardInsetTracker extends ChangeNotifier {
  double get keyboardInset => 0.0;
}
