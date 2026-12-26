/// Window width breakpoints aligned with adaptive Material guidance.
abstract final class AppBreakpoints {
  /// Below this width, render compact mobile layouts (bottom navigation bar).
  static const double medium = 600;

  /// At or above this width, render expanded tablet/desktop layouts.
  static const double expanded = 1024;
}

enum ScreenSizeClass { compact, medium, expanded }

ScreenSizeClass screenSizeClassForWidth(double width) {
  if (width >= AppBreakpoints.expanded) {
    return ScreenSizeClass.expanded;
  }
  if (width >= AppBreakpoints.medium) {
    return ScreenSizeClass.medium;
  }
  return ScreenSizeClass.compact;
}
