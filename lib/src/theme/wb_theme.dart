import 'package:flutter/widgets.dart';

/// The minimum row heights for keyboard and pointer workflows.
enum WbDensity {
  compact(30),
  comfortable(38);

  const WbDensity(this.height);
  final double height;
}

/// Semantic colors for controls and the surfaces that host them.
@immutable
class WbColors {
  const WbColors({
    required this.surface,
    required this.canvas,
    required this.foreground,
    required this.muted,
    required this.border,
    required this.accent,
    required this.highlight,
    required this.error,
  });

  static const light = WbColors(
    surface: Color(0xFFFFFFFF),
    canvas: Color(0xFFF6F8FB),
    foreground: Color(0xFF20242B),
    muted: Color(0xFF606B7E),
    border: Color(0xFFD1D7E1),
    accent: Color(0xFF245BD6),
    highlight: Color(0xFFEBF1FF),
    error: Color(0xFFBC293B),
  );
  static const dark = WbColors(
    surface: Color(0xFF191C21),
    canvas: Color(0xFF121418),
    foreground: Color(0xFFE8EBF0),
    muted: Color(0xFFA8B2C2),
    border: Color(0xFF454B56),
    accent: Color(0xFF91B5FF),
    highlight: Color(0xFF223555),
    error: Color(0xFFFF9DA8),
  );

  final Color surface;
  final Color canvas;
  final Color foreground;
  final Color muted;
  final Color border;
  final Color accent;
  final Color highlight;
  final Color error;

  WbColors copyWith({
    Color? surface,
    Color? canvas,
    Color? foreground,
    Color? muted,
    Color? border,
    Color? accent,
    Color? highlight,
    Color? error,
  }) => WbColors(
    surface: surface ?? this.surface,
    canvas: canvas ?? this.canvas,
    foreground: foreground ?? this.foreground,
    muted: muted ?? this.muted,
    border: border ?? this.border,
    accent: accent ?? this.accent,
    highlight: highlight ?? this.highlight,
    error: error ?? this.error,
  );
}

/// Immutable control defaults. Text inherits the host's font family.
@immutable
class WbThemeData {
  const WbThemeData({
    this.colors = WbColors.light,
    this.density = WbDensity.comfortable,
    this.body = const TextStyle(fontSize: 14, height: 1.4),
    this.caption = const TextStyle(fontSize: 12, height: 1.4),
    this.title = const TextStyle(
      fontSize: 16,
      height: 1.4,
      fontWeight: FontWeight.w600,
    ),
    this.radius = 6,
    this.popupRadius = 8,
    this.unit = 4,
    this.motion = const Duration(milliseconds: 100),
  }) : assert(radius >= 0 && popupRadius >= 0 && unit > 0);

  static const light = WbThemeData();
  static const dark = WbThemeData(colors: WbColors.dark);

  final WbColors colors;
  final WbDensity density;
  final TextStyle body;
  final TextStyle caption;
  final TextStyle title;
  final double radius;
  final double popupRadius;

  /// Base spacing step in logical pixels.
  final double unit;
  final Duration motion;

  Duration motionOf(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true
      ? Duration.zero
      : motion;

  WbThemeData copyWith({
    WbColors? colors,
    WbDensity? density,
    TextStyle? body,
    TextStyle? caption,
    TextStyle? title,
    double? radius,
    double? popupRadius,
    double? unit,
    Duration? motion,
  }) => WbThemeData(
    colors: colors ?? this.colors,
    density: density ?? this.density,
    body: body ?? this.body,
    caption: caption ?? this.caption,
    title: title ?? this.title,
    radius: radius ?? this.radius,
    popupRadius: popupRadius ?? this.popupRadius,
    unit: unit ?? this.unit,
    motion: motion ?? this.motion,
  );
}

/// Optional subtree override. Without this widget, platform brightness is used.
class WbTheme extends InheritedWidget {
  const WbTheme({super.key, required this.data, required super.child});

  final WbThemeData data;

  static WbThemeData of(BuildContext context) {
    final theme = context.dependOnInheritedWidgetOfExactType<WbTheme>();
    if (theme != null) return theme.data;
    return MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark
        ? WbThemeData.dark
        : WbThemeData.light;
  }

  @override
  bool updateShouldNotify(WbTheme oldWidget) => data != oldWidget.data;
}
