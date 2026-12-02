import 'package:flutter/material.dart';

/// The palette from the FigCraft mockup (`~/craft-out/peal-mockup.figcraft`).
///
/// Material's [ColorScheme] covers primary/surface, but the design also needs a
/// muted card, a border and a soft accent. Those live here so a widget asks
/// `context.colors.accentSoft` instead of guessing a shade.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.card,
    required this.border,
    required this.ink,
    required this.sec,
    required this.accent,
    required this.accentSoft,
    required this.muted,
    required this.mutedInk,
    required this.trackOff,
    required this.onAccent,
  });

  final Color bg;
  final Color card;
  final Color border;
  final Color ink;
  final Color sec;
  final Color accent;
  final Color accentSoft;
  final Color muted;
  final Color mutedInk;
  final Color trackOff;

  /// Text and icon colour on top of [accent].
  final Color onAccent;

  static const light = AppColors(
    bg: Color(0xFFF6F5F2),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFE7E3DB),
    ink: Color(0xFF17171A),
    sec: Color(0xFF7A7880),
    accent: Color(0xFFC2410C),
    accentSoft: Color(0xFFFBEDE6),
    muted: Color(0xFFEFEDE8),
    mutedInk: Color(0xFF9A98A0),
    trackOff: Color(0xFFD6D3CC),
    onAccent: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    bg: Color(0xFF0F1115),
    card: Color(0xFF171A20),
    border: Color(0xFF272B34),
    ink: Color(0xFFF3F4F6),
    sec: Color(0xFF8B93A1),
    accent: Color(0xFFF97316),
    accentSoft: Color(0xFF2C1A10),
    muted: Color(0xFF1B1F26),
    mutedInk: Color(0xFF6B7385),
    trackOff: Color(0xFF3A3F49),
    onAccent: Color(0xFF14171C),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? card,
    Color? border,
    Color? ink,
    Color? sec,
    Color? accent,
    Color? accentSoft,
    Color? muted,
    Color? mutedInk,
    Color? trackOff,
    Color? onAccent,
  }) =>
      AppColors(
        bg: bg ?? this.bg,
        card: card ?? this.card,
        border: border ?? this.border,
        ink: ink ?? this.ink,
        sec: sec ?? this.sec,
        accent: accent ?? this.accent,
        accentSoft: accentSoft ?? this.accentSoft,
        muted: muted ?? this.muted,
        mutedInk: mutedInk ?? this.mutedInk,
        trackOff: trackOff ?? this.trackOff,
        onAccent: onAccent ?? this.onAccent,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      sec: Color.lerp(sec, other.sec, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      trackOff: Color.lerp(trackOff, other.trackOff, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    secondary: c.accent,
    onSecondary: c.onAccent,
    error: const Color(0xFFB3261E),
    onError: Colors.white,
    surface: c.bg,
    onSurface: c.ink,
    outline: c.border,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Inter',
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      foregroundColor: c.ink,
    ),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(color: c.bg),
      behavior: SnackBarBehavior.floating,
    ),
    textTheme: Typography.material2021(colorScheme: scheme)
        .black
        .apply(fontFamily: 'Inter', bodyColor: c.ink, displayColor: c.ink),
  );
}