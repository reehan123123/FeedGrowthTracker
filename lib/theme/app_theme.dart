import 'package:flutter/material.dart';

import '../core/models.dart';

class AppColors {
  static const ivory = Color(0xffFFFAF3);
  static const ink = Color(0xff3A2F3C);
  static const muted = Color(0xff7D7180);
  static const danger = Color(0xffC9485B);
  static const dangerSoft = Color(0xffE5677D);
}

/// Per-baby accent palette. Attached to [ThemeData] so the whole app recolours
/// (with an animated transition) when the active baby changes.
@immutable
class BabyPalette extends ThemeExtension<BabyPalette> {
  const BabyPalette({
    required this.primary,
    required this.deep,
    required this.soft,
    required this.tint,
    required this.accent,
    required this.accentSoft,
    required this.name,
  });

  final Color primary;
  final Color deep;
  final Color soft;
  final Color tint;
  final Color accent;
  final Color accentSoft;
  final String name;

  static const girl = BabyPalette(
    primary: Color(0xffE0708F),
    deep: Color(0xffB84A6C),
    soft: Color(0xffFBD5DF),
    tint: Color(0xffFFF0F3),
    accent: Color(0xffF4A57C),
    accentSoft: Color(0xffFFE3D3),
    name: 'Blush rose',
  );
  static const boy = BabyPalette(
    primary: Color(0xff5AA3D6),
    deep: Color(0xff3A7CB0),
    soft: Color(0xffD3E9F8),
    tint: Color(0xffEEF7FD),
    accent: Color(0xff5DBDB3),
    accentSoft: Color(0xffD5F0EC),
    name: 'Sky blue',
  );
  static const neutral = BabyPalette(
    primary: Color(0xff9B82C9),
    deep: Color(0xff7559A6),
    soft: Color(0xffE4DAF5),
    tint: Color(0xffF5F0FC),
    accent: Color(0xffF2A883),
    accentSoft: Color(0xffFFE4D6),
    name: 'Lavender peach',
  );

  static BabyPalette of(BabySex? sex) => switch (sex) {
    BabySex.girl => girl,
    BabySex.boy => boy,
    _ => neutral,
  };

  @override
  BabyPalette copyWith({
    Color? primary,
    Color? deep,
    Color? soft,
    Color? tint,
    Color? accent,
    Color? accentSoft,
    String? name,
  }) => BabyPalette(
    primary: primary ?? this.primary,
    deep: deep ?? this.deep,
    soft: soft ?? this.soft,
    tint: tint ?? this.tint,
    accent: accent ?? this.accent,
    accentSoft: accentSoft ?? this.accentSoft,
    name: name ?? this.name,
  );

  @override
  BabyPalette lerp(ThemeExtension<BabyPalette>? other, double t) {
    if (other is! BabyPalette) return this;
    return BabyPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      deep: Color.lerp(deep, other.deep, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      name: t < 0.5 ? name : other.name,
    );
  }
}

extension AppContext on BuildContext {
  BabyPalette get palette =>
      Theme.of(this).extension<BabyPalette>() ?? BabyPalette.neutral;
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
  Duration motion([int ms = 220]) =>
      reduceMotion ? Duration.zero : Duration(milliseconds: ms);
}

ThemeData appTheme(BabySex? sex) {
  final p = BabyPalette.of(sex);
  final scheme = ColorScheme.fromSeed(seedColor: p.primary).copyWith(
    primary: p.primary,
    onPrimary: Colors.white,
    primaryContainer: p.soft,
    onPrimaryContainer: p.deep,
    secondary: p.accent,
    secondaryContainer: p.accentSoft,
    surface: Colors.white,
    onSurface: AppColors.ink,
    error: AppColors.danger,
  );
  final base = ThemeData(brightness: Brightness.light, useMaterial3: true);
  final text = base.textTheme
      .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink)
      .copyWith(
        displayLarge: const TextStyle(
          fontSize: 60,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.5,
          color: AppColors.ink,
        ),
        headlineLarge: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          color: AppColors.ink,
        ),
        headlineMedium: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: AppColors.ink,
        ),
        headlineSmall: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
        titleLarge: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        titleMedium: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        bodyLarge: const TextStyle(fontSize: 16, height: 1.45),
        bodyMedium: const TextStyle(fontSize: 14.5, height: 1.45),
        labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      );

  OutlineInputBorder border(Color color, [double width = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: AppColors.ivory,
    extensions: [p],
    splashFactory: InkSparkle.splashFactory,
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      labelStyle: const TextStyle(color: AppColors.muted),
      border: border(p.soft),
      enabledBorder: border(p.soft),
      focusedBorder: border(p.primary, 2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        backgroundColor: p.primary,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 54),
        foregroundColor: p.deep,
        side: BorderSide(color: p.soft, width: 1.5),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.deep,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.ivory,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dividerTheme: DividerThemeData(color: p.soft, thickness: 1),
  );
}
