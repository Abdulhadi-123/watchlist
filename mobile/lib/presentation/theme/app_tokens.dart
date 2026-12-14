import 'package:material_ui/material_ui.dart';

/// Design tokens: the raw values the whole UI is built from. Widgets read them through the theme (colors) or use
/// these constants directly (spacing, radii), so a visual change is one edit here instead of a hunt through screens.
abstract final class AppColors {
  static const background = Color(0xFF0E0E12);
  static const surface = Color(0xFF17171D);
  static const surfaceHigh = Color(0xFF22222A);
  static const surfaceHighest = Color(0xFF2C2C36);
  static const outline = Color(0xFF3A3A46);

  /// The TV Time-style yellow accent.
  static const accent = Color(0xFFFFD60A);
  static const onAccent = Color(0xFF141414);
  static const accentContainer = Color(0xFF3D3410);

  static const textPrimary = Color(0xFFF4F4F6);
  static const textSecondary = Color(0xFFA1A1AD);
  static const error = Color(0xFFFF6B6B);

  static const watchlist = Color(0xFF5AA9FF);
  static const watching = accent;
  static const completed = Color(0xFF4CD486);
  static const dropped = error;
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppRadius {
  static const sm = 6.0;
  static const md = 10.0;
  static const lg = 16.0;
}

/// Window widths where the layout changes (Material 3 window size classes).
abstract final class AppBreakpoints {
  static const medium = 600.0;
  static const expanded = 840.0;

  /// Content wider than this is centered instead of stretched.
  static const maxContentWidth = 1000.0;
}
