import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Skala tipografi proporsional aplikasi (base font 14px -> 16px).
///
/// Menjaga rasio keterbacaan di seluruh elemen UI mulai dari label mikro,
/// teks isi, input, tombol, navigasi, hingga judul halaman.
class AppTextScale {
  const AppTextScale._();

  static const double micro = 11; // sebelumnya 8-9
  static const double caption = 12; // sebelumnya 10
  static const double label = 13; // sebelumnya 11
  static const double bodySmall = 14; // sebelumnya 12
  static const double bodyMedium = 15; // sebelumnya 13
  static const double body = 16; // sebelumnya 14 (base font)
  static const double bodyLarge = 17; // sebelumnya 15
  static const double titleSmall = 18; // sebelumnya 16
  static const double titleMedium = 19; // sebelumnya 17
  static const double title = 20; // sebelumnya 18
  static const double headingSmall = 22; // sebelumnya 20
  static const double heading = 24; // sebelumnya 22
  static const double headingLarge = 26; // sebelumnya 24
  static const double display = 28; // sebelumnya 26
  static const double plateConfirm = 34; // sebelumnya 32
  static const double plateScan = 36; // sebelumnya 34
}

/// Tema tunggal aplikasi.
///
/// Mengatur skema warna dan skala tipografi proporsional (base 14px -> 16px)
/// untuk seluruh elemen UI bawaan maupun komponen kustom.
class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.spPrimary,
      primary: AppColors.spPrimary,
      surface: AppColors.spSurface,
    );
    final base = Typography.material2021().black.apply(
          bodyColor: AppColors.spInk,
          displayColor: AppColors.spInk,
        );
    final textTheme = base.copyWith(
      displaySmall: base.displaySmall?.copyWith(fontSize: 38),
      headlineLarge: base.headlineLarge?.copyWith(fontSize: 34),
      headlineMedium: base.headlineMedium?.copyWith(fontSize: 30),
      headlineSmall: base.headlineSmall?.copyWith(fontSize: AppTextScale.headingLarge),
      titleLarge: base.titleLarge?.copyWith(fontSize: AppTextScale.heading),
      titleMedium: base.titleMedium?.copyWith(fontSize: AppTextScale.titleSmall),
      titleSmall: base.titleSmall?.copyWith(fontSize: AppTextScale.body),
      bodyLarge: base.bodyLarge?.copyWith(fontSize: AppTextScale.titleSmall),
      bodyMedium: base.bodyMedium?.copyWith(fontSize: AppTextScale.body),
      bodySmall: base.bodySmall?.copyWith(fontSize: AppTextScale.bodySmall),
      labelLarge: base.labelLarge?.copyWith(fontSize: AppTextScale.body),
      labelMedium: base.labelMedium?.copyWith(fontSize: AppTextScale.bodySmall),
      labelSmall: base.labelSmall?.copyWith(fontSize: AppTextScale.label),
    );
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.spBg,
      colorScheme: scheme,
      textTheme: textTheme,
      inputDecorationTheme: const InputDecorationTheme(
        hintStyle: TextStyle(fontSize: AppTextScale.bodySmall, color: AppColors.spInk4),
        labelStyle: TextStyle(fontSize: AppTextScale.body, color: AppColors.spInk3),
        floatingLabelStyle: TextStyle(fontSize: AppTextScale.body),
        errorStyle: TextStyle(fontSize: AppTextScale.label),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.spPrimary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontSize: AppTextScale.body,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.spPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: AppTextScale.body,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          textStyle: const TextStyle(
            fontSize: AppTextScale.bodyMedium,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(
            fontSize: AppTextScale.bodySmall,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        selectedLabelStyle: TextStyle(
          fontSize: AppTextScale.label,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: AppTextScale.label,
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.spSurface,
        titleTextStyle: const TextStyle(
          fontSize: AppTextScale.title,
          fontWeight: FontWeight.w700,
          color: AppColors.spInk,
        ),
        contentTextStyle: const TextStyle(
          fontSize: AppTextScale.bodyMedium,
          height: 1.4,
          color: AppColors.spInk2,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: const TextStyle(
          fontSize: AppTextScale.bodySmall,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    );
  }
}

/// Jarak baku antarelemen.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Radius sudut baku.
class AppRadius {
  const AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
}
