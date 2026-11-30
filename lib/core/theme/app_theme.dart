import 'package:flutter/material.dart';

import '../../domain/enums.dart';

/// Цвета приложения (из ТЗ), подобранные с контрастом текста ≥ 4,5:1.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color navy; // основной #13294B: шапки, главные кнопки
  final Color onNavy; // текст на navy
  final Color onNavyMuted; // второстепенный текст на navy
  final Color bg; // фон экранов
  final Color card; // карточки
  final Color text; // основной текст
  final Color muted; // второстепенный текст
  final Color border;
  final Color partText; // «× цена детали»
  final Color serviceText; // «+ работа»
  final Color orange; // акцент услуг и кнопка «Отправить»
  final Color onOrange;
  final Color chipBg; // нейтральные плашки
  final Color warnBg; // подсветка старой цены

  const AppColors({
    required this.navy,
    required this.onNavy,
    required this.onNavyMuted,
    required this.bg,
    required this.card,
    required this.text,
    required this.muted,
    required this.border,
    required this.partText,
    required this.serviceText,
    required this.orange,
    required this.onOrange,
    required this.chipBg,
    required this.warnBg,
  });

  static const light = AppColors(
    navy: Color(0xFF13294B),
    onNavy: Colors.white,
    onNavyMuted: Color(0xFFC9D2E0),
    bg: Color(0xFFF3F5F8),
    card: Colors.white,
    text: Color(0xFF1C2430),
    muted: Color(0xFF5E6A78),
    border: Color(0xFFD5DBE4),
    partText: Color(0xFF13294B),
    serviceText: Color(0xFFA9561A),
    orange: Color(0xFFE8833A),
    onOrange: Color(0xFF13294B),
    chipBg: Color(0xFFE8ECF2),
    warnBg: Color(0xFFFDF0E2),
  );

  static const dark = AppColors(
    navy: Color(0xFF1B3A66),
    onNavy: Colors.white,
    onNavyMuted: Color(0xFFC9D2E0),
    bg: Color(0xFF0F1621),
    card: Color(0xFF1A2433),
    text: Color(0xFFE8EDF4),
    muted: Color(0xFFA7B1BE),
    border: Color(0xFF2E3B4F),
    partText: Color(0xFF9FB4D9),
    serviceText: Color(0xFFF2A766),
    orange: Color(0xFFE8833A),
    onOrange: Color(0xFF13294B),
    chipBg: Color(0xFF243146),
    warnBg: Color(0xFF3A2A18),
  );

  static AppColors of(BuildContext c) => Theme.of(c).extension<AppColors>()!;

  /// Цвета плашек статусов: (фон, текст).
  (Color, Color) status(EstimateStatus s) {
    final isDark = bg.computeLuminance() < 0.2;
    return switch (s) {
      EstimateStatus.draft => isDark ? (const Color(0xFF243146), const Color(0xFFC9D2E0)) : (const Color(0xFFE8ECF2), const Color(0xFF13294B)),
      EstimateStatus.sent => isDark ? (const Color(0xFF3A2A18), const Color(0xFFF2C38F)) : (const Color(0xFFFDF0E2), const Color(0xFF8A4B12)),
      EstimateStatus.approved => isDark ? (const Color(0xFF1C2F4D), const Color(0xFF9FC1F0)) : (const Color(0xFFE2ECFA), const Color(0xFF1D4F91)),
      EstimateStatus.inWork => isDark ? (const Color(0xFF173326), const Color(0xFF8FD3AE)) : (const Color(0xFFE3F3EA), const Color(0xFF17633F)),
      EstimateStatus.closed => isDark ? (const Color(0xFF2A2F36), const Color(0xFFB4BCC6)) : (const Color(0xFFECEEF1), const Color(0xFF4A5563)),
    };
  }

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => t < 0.5 ? this : (other as AppColors? ?? this);
}

class AppTheme {
  static ThemeData light() => _build(Brightness.light, AppColors.light);
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness b, AppColors c) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF13294B), brightness: b).copyWith(
      primary: b == Brightness.light ? c.navy : const Color(0xFF9FB4D9),
      onPrimary: b == Brightness.light ? Colors.white : const Color(0xFF0F1621),
      surface: c.card,
      onSurface: c.text,
      secondary: c.orange,
      onSecondary: c.onOrange,
    );
    const r12 = BorderRadius.all(Radius.circular(12));
    const r14 = BorderRadius.all(Radius.circular(14));
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: c.bg,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: const TextStyle(fontFamily: 'Inter', fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        border: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(10)), borderSide: BorderSide(color: c.border)),
        enabledBorder:
            OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(10)), borderSide: BorderSide(color: c.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(10)), borderSide: BorderSide(color: scheme.primary, width: 2)),
        labelStyle: TextStyle(color: c.muted, fontWeight: FontWeight.w600),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          backgroundColor: c.navy,
          foregroundColor: Colors.white,
          shape: const RoundedRectangleBorder(borderRadius: r14),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: scheme.primary,
          side: BorderSide(color: c.border),
          shape: const RoundedRectangleBorder(borderRadius: r12),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48))),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: c.border),
        backgroundColor: c.card,
        selectedColor: c.navy,
        labelStyle: TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: c.text),
        secondaryLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: Colors.white, fontWeight: FontWeight.w600),
        checkmarkColor: Colors.white,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.card,
        indicatorColor: c.chipBg,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? scheme.primary : c.muted,
            )),
        iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(color: s.contains(WidgetState.selected) ? scheme.primary : c.muted)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      ),
      dialogTheme: DialogThemeData(backgroundColor: c.card, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16)))),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      listTileTheme: ListTileThemeData(iconColor: c.muted, minVerticalPadding: 10),
    );
  }
}
