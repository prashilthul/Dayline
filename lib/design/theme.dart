import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Semantic type roles. JetBrains Mono is bundled, so the terminal readout is
/// identical on every device and never falls back to a system serif.
abstract final class Type {
  static const String family = 'JetBrainsMono';
  static const List<FontFeature> _features = [FontFeature.enable('liga')];

  static TextStyle _base({
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.5,
    double tracking = 0,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: tracking,
      color: color,
      fontFeatures: _features,
    );
  }

  /// Quote display sizes, chosen by length so long quotes stay on screen.
  static TextStyle quote(Color c, double size) =>
      _base(size: size, weight: FontWeight.w400, color: c, height: 1.5, tracking: -0.5);

  static TextStyle author(Color c) =>
      _base(size: 12.5, weight: FontWeight.w400, color: c, height: 1.3, tracking: 0.1);

  static TextStyle source(Color c) =>
      _base(size: 9, weight: FontWeight.w700, color: c, height: 1.2, tracking: 1.5);

  static TextStyle heading(Color c) =>
      _base(size: 22, weight: FontWeight.w700, color: c, height: 1.2, tracking: -0.4);

  /// The display line that carries an onboarding step. Sized in steps so a
  /// long step still centres on one screen.
  static TextStyle display(Color c, {double size = 28}) =>
      _base(size: size, weight: FontWeight.w700, color: c, height: 1.22, tracking: -0.8);

  static double displaySize(String text) {
    if (text.length > 40) return 24;
    if (text.length > 26) return 26;
    return 28;
  }

  static TextStyle body(Color c) =>
      _base(size: 13, weight: FontWeight.w400, color: c, height: 1.55, tracking: -0.1);

  static TextStyle caption(Color c) =>
      _base(size: 11, weight: FontWeight.w400, color: c, height: 1.45, tracking: 0);

  static TextStyle label(Color c) =>
      _base(size: 9.5, weight: FontWeight.w700, color: c, height: 1, tracking: 1.4);

  static TextStyle action(Color c) =>
      _base(size: 11, weight: FontWeight.w700, color: c, height: 1, tracking: 2.2);

  static TextStyle key(Color c) =>
      _base(size: 12, weight: FontWeight.w700, color: c, height: 1, tracking: 0);

  static TextStyle mono(Color c, {double size = 10, FontWeight weight = FontWeight.w700}) =>
      _base(size: size, weight: weight, color: c, height: 1, tracking: 1.2);

  /// Steps the quote type down as the text grows, and again when the stage is
  /// short, so a long quote on a small phone still fits without scrolling.
  static double quoteSize(String text, {double available = 600}) {
    var size = switch (text.length ~/ 28) {
      <= 1 => 27.0,
      2 => 25.0,
      3 => 24.0,
      4 => 22.0,
      5 => 20.0,
      _ => 18.0,
    };
    if (available < 420) size -= 2;
    if (available < 320) size -= 2;
    return size.clamp(15.0, 27.0);
  }

  static ThemeData material(DaylineColors k, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: k.btn,
      onPrimary: k.btnInk,
      secondary: k.accent,
      onSecondary: k.keyInk,
      error: k.error,
      onError: const Color(0xFFFDFFF7),
      surface: k.bg,
      onSurface: k.ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: k.bg,
      fontFamily: family,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      textTheme: TextTheme(
        bodyMedium: body(k.ink),
        labelLarge: label(k.ink),
      ),
    );
  }
}

/// Exposes the palette and the mode to the widget tree without a package.
class DaylineTheme extends InheritedWidget {
  const DaylineTheme({super.key, required this.colors, required this.isDark, required super.child});

  final DaylineColors colors;
  final bool isDark;

  static DaylineColors colorsOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DaylineTheme>()!.colors;

  static bool isDarkOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DaylineTheme>()!.isDark;

  @override
  bool updateShouldNotify(DaylineTheme oldWidget) =>
      oldWidget.colors != colors || oldWidget.isDark != isDark;
}
