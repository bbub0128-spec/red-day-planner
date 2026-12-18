import 'package:material_ui/material_ui.dart';

import 'models/special_day.dart';

abstract final class AppColors {
  static const ink = Color(0xFF1B2430);
  static const muted = Color(0xFF5C6672);
  static const line = Color(0xFFD5DBDD);
  static const desk = Color(0xFFE9EEEE);
  static const paper = Color(0xFFFFFFFF);
  static const red = Color(0xFFCF2336);
  static const redTint = Color(0xFFFBE7E9);
  static const blue = Color(0xFF2E5AAC);
  static const green = Color(0xFF23704F);
  static const amber = Color(0xFF8A5A12);

  static Color ofKind(DayKind kind) => switch (kind) {
    DayKind.holiday || DayKind.national => red,
    DayKind.anniversary => blue,
    DayKind.solarTerm => green,
    DayKind.sundry => amber,
  };
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.red,
    primary: AppColors.red,
    onPrimary: Colors.white,
    surface: AppColors.paper,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outlineVariant: AppColors.line,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Pretendard',
    scaffoldBackgroundColor: AppColors.desk,
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(64, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(64, 44),
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.paper,
      border: OutlineInputBorder(),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.line),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.paper),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.ink,
      behavior: SnackBarBehavior.floating,
      width: 420,
    ),
  );
}
