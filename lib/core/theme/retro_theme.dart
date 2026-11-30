import 'package:flutter/material.dart';

/// Ретро-тема в духе Android 2012 (Holo): синие панели, объёмные кнопки,
/// крупные элементы. Основа — Material 3, поверх — свои цвета и формы.
class RetroColors {
  static const holoBlue = Color(0xFF33B5E5);
  static const holoBlueDark = Color(0xFF0099CC);
  static const panelTop = Color(0xFF2E7DB8);
  static const panelBottom = Color(0xFF1B5A8C);
  static const panelTopDark = Color(0xFF1F4E73);
  static const panelBottomDark = Color(0xFF102C44);
  static const green = Color(0xFF669900);
  static const orange = Color(0xFFFF8800);
  static const red = Color(0xFFCC0000);
  static const lightBg = Color(0xFFE8ECEF);
  static const darkBg = Color(0xFF111111);
  static const darkCard = Color(0xFF222428);
}

/// Доп. цвета для ретро-виджетов, доступны через Theme.of(context).extension.
@immutable
class RetroPalette extends ThemeExtension<RetroPalette> {
  final Color panelTop;
  final Color panelBottom;
  final Color panelText;
  final Color bevelLight;
  final Color bevelDark;
  final Color cardBorder;

  const RetroPalette({
    required this.panelTop,
    required this.panelBottom,
    required this.panelText,
    required this.bevelLight,
    required this.bevelDark,
    required this.cardBorder,
  });

  static RetroPalette of(BuildContext context) => Theme.of(context).extension<RetroPalette>()!;

  LinearGradient get panelGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [panelTop, panelBottom],
      );

  @override
  RetroPalette copyWith({Color? panelTop, Color? panelBottom, Color? panelText, Color? bevelLight, Color? bevelDark, Color? cardBorder}) =>
      RetroPalette(
        panelTop: panelTop ?? this.panelTop,
        panelBottom: panelBottom ?? this.panelBottom,
        panelText: panelText ?? this.panelText,
        bevelLight: bevelLight ?? this.bevelLight,
        bevelDark: bevelDark ?? this.bevelDark,
        cardBorder: cardBorder ?? this.cardBorder,
      );

  @override
  RetroPalette lerp(ThemeExtension<RetroPalette>? other, double t) {
    if (other is! RetroPalette) return this;
    return RetroPalette(
      panelTop: Color.lerp(panelTop, other.panelTop, t)!,
      panelBottom: Color.lerp(panelBottom, other.panelBottom, t)!,
      panelText: Color.lerp(panelText, other.panelText, t)!,
      bevelLight: Color.lerp(bevelLight, other.bevelLight, t)!,
      bevelDark: Color.lerp(bevelDark, other.bevelDark, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}

class RetroTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: RetroColors.holoBlueDark,
      brightness: b,
    ).copyWith(
      primary: dark ? RetroColors.holoBlue : RetroColors.holoBlueDark,
      onPrimary: Colors.white,
      surface: dark ? RetroColors.darkCard : Colors.white,
      error: RetroColors.red,
    );

    final palette = RetroPalette(
      panelTop: dark ? RetroColors.panelTopDark : RetroColors.panelTop,
      panelBottom: dark ? RetroColors.panelBottomDark : RetroColors.panelBottom,
      panelText: Colors.white,
      bevelLight: dark ? Colors.white24 : Colors.white,
      bevelDark: dark ? Colors.black : const Color(0xFF8A9BA8),
      cardBorder: dark ? const Color(0xFF3A3F45) : const Color(0xFFC5CDD3),
    );

    const radius = BorderRadius.all(Radius.circular(4)); // угловатость 2012 года

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: 'NotoSans',
      scaffoldBackgroundColor: dark ? RetroColors.darkBg : RetroColors.lightBg,
      extensions: [palette],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.panelBottom,
        foregroundColor: Colors.white,
        elevation: 4,
        scrolledUnderElevation: 4,
        centerTitle: false,
        titleTextStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
      ),
      cardTheme: CardThemeData(
        elevation: 1.5,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: palette.cardBorder)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF1A1C1F) : Colors.white,
        border: const OutlineInputBorder(borderRadius: radius),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: palette.cardBorder)),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          elevation: 3,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
        elevation: 6,
        sizeConstraints: const BoxConstraints.tightFor(width: 64, height: 64),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.panelBottom,
        indicatorColor: Colors.white24,
        height: 68,
        iconTheme: WidgetStateProperty.all(const IconThemeData(color: Colors.white, size: 28)),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontFamily: 'NotoSans', color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      listTileTheme: const ListTileThemeData(minVerticalPadding: 10, contentPadding: EdgeInsets.symmetric(horizontal: 12)),
      chipTheme: const ChipThemeData(shape: RoundedRectangleBorder(borderRadius: radius), labelStyle: TextStyle(fontSize: 15)),
      dividerTheme: DividerThemeData(color: palette.cardBorder, thickness: 1),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
