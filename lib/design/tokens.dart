import 'package:flutter/widgets.dart';

/// The four colours the product owns. Nothing here is pure white or pure black:
/// dark mode is the ink itself, so the palette never gains a derived black.
class DaylineColors {
  const DaylineColors({
    required this.bg,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.line,
    required this.accent,
    required this.accentInk,
    required this.accentSoft,
    required this.live,
    required this.liveInk,
    required this.btn,
    required this.btnInk,
    required this.keyBg,
    required this.keyInk,
    required this.band,
    required this.pill,
    required this.pillInk,
    required this.error,
  });

  final Color bg;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color line;
  final Color accent;
  final Color accentInk;
  final Color accentSoft;
  final Color live;
  final Color liveInk;

  /// Primary action block: green in both modes.
  final Color btn;
  final Color btnInk;

  /// The key hint inside the primary action.
  final Color keyBg;
  final Color keyInk;

  /// Active navigation band.
  final Color band;

  /// Reminder status pill.
  final Color pill;
  final Color pillInk;

  /// Rejected input. Paired with copy, never colour alone.
  final Color error;

  /// Grouped rows and quiet controls: the page, one step towards the ink.
  Color get surface => Color.lerp(bg, ink, 0.05)!;

  /// Text and icons sitting on the lavender accent, in either mode.
  Color get onAccent => const Color(0xFF2C2850);

  /// paper #FDFFF7, ink #50514F, lavender #B4ADEA, green #59FFA0.
  /// Dark mode sits on a deeper charcoal, #2A2B29.
  static const light = DaylineColors(
    bg: Color(0xFFFDFFF7),
    ink: Color(0xFF50514F),
    ink2: Color(0xFF565854),
    ink3: Color(0xFF65675F),
    line: Color(0x3350514F),
    accent: Color(0xFFB4ADEA),
    accentInk: Color(0xFF4B448C),
    accentSoft: Color(0x4DB4ADEA),
    live: Color(0xFF59FFA0),
    liveInk: Color(0xFF2F3A32),
    btn: Color(0xFF59FFA0),
    btnInk: Color(0xFF2F3A32),
    keyBg: Color(0xFF50514F),
    keyInk: Color(0xFFFDFFF7),
    band: Color(0x4DB4ADEA),
    pill: Color(0x5959FFA0),
    pillInk: Color(0xFF2F3A32),
    error: Color(0xFFB4473C),
  );

  static const dark = DaylineColors(
    bg: Color(0xFF2A2B29),
    ink: Color(0xFFFDFFF7),
    ink2: Color(0xFFE4E6DC),
    ink3: Color(0xFFD4D6CC),
    line: Color(0x2EFDFFF7),
    accent: Color(0xFFB4ADEA),
    accentInk: Color(0xFFE9E5FF),
    accentSoft: Color(0x38B4ADEA),
    live: Color(0xFF59FFA0),
    liveInk: Color(0xFF2F3A32),
    btn: Color(0xFF59FFA0),
    btnInk: Color(0xFF2F3A32),
    keyBg: Color(0xFFB4ADEA),
    keyInk: Color(0xFF2C2850),
    band: Color(0x52B4ADEA),
    pill: Color(0x4D59FFA0),
    pillInk: Color(0xFFFDFFF7),
    error: Color(0xFFFFB4A8),
  );
}

/// Spacing rhythm: everything is a multiple of four.
abstract final class Space {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;

  /// Page gutter on the reading surface.
  static const double gutter = 22;
  static const double measure = 336;
  /// One radius for every surface and control.
  static const double radius = 12;
}

/// Motion budget. Motion explains change, it never decorates.
abstract final class Motion {
  static const Duration quick = Duration(milliseconds: 120);
  static const Duration change = Duration(milliseconds: 180);
  static const Duration route = Duration(milliseconds: 260);
  static const Duration entrance = Duration(milliseconds: 420);

  /// One onboarding card turning over.
  static const Duration turn = Duration(milliseconds: 620);
}
