/// Hardware safe-area insets resolved from the host environment.
class PlatformSafeAreaInsets {
  const PlatformSafeAreaInsets({this.top = 0, this.bottom = 0});

  final double top;
  final double bottom;
}

PlatformSafeAreaInsets readPlatformSafeAreaInsets() =>
    const PlatformSafeAreaInsets();
