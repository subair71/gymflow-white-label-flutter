import 'package:flutter/material.dart';
import '../config/tenant_brand_config.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light(TenantBrandConfig brand) {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: brand.primaryColor,
      onPrimary: Colors.white,
      primaryContainer: brand.primaryContainerColor,
      onPrimaryContainer: const Color(0xFFFFDDD9),
      secondary: const Color(0xFF545F73),
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lightSecondaryContainer,
      onSecondaryContainer: AppColors.lightOnSecondaryContainer,
      tertiary: AppColors.lightTertiary,
      onTertiary: Colors.white,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightOnSurface,
      surfaceContainerLowest: AppColors.lightSurfaceLowest,
      surfaceContainerLow: AppColors.lightSurfaceLow,
      surfaceContainer: AppColors.lightSurfaceContainer,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightOutlineVariant,
      inverseSurface: AppColors.lightInverseSurface,
      onInverseSurface: AppColors.lightInverseOnSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightSurface,
      textTheme: TextTheme(
        displaySmall: AppTypography.displayLg(AppColors.lightOnSurface),
        headlineMedium: AppTypography.headlineMd(AppColors.lightOnSurface),
        titleLarge: AppTypography.titleLg(AppColors.lightOnSurface),
        titleMedium: AppTypography.titleMd(AppColors.lightOnSurface),
        bodyMedium: AppTypography.bodyMd(AppColors.lightOnSurface),
        labelMedium: AppTypography.labelMd(AppColors.lightOutline),
        labelSmall: AppTypography.labelSm(AppColors.lightOutline),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurfaceLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.lightOutlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand.primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTypography.labelMd(Colors.white).copyWith(fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand.primaryColor,
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: AppColors.lightOutlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurfaceLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightOutlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightOutlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: brand.primaryColor, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData dark(TenantBrandConfig brand) {
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: const Color(0xFFFFB4AB),
      onPrimary: const Color(0xFF690005),
      primaryContainer: brand.primaryContainerColor,
      onPrimaryContainer: const Color(0xFFFFDDD9),
      secondary: const Color(0xFFBCC7DE),
      onSecondary: const Color(0xFF263143),
      secondaryContainer: const Color(0xFF3E495D),
      onSecondaryContainer: AppColors.darkOnSurface,
      tertiary: const Color(0xFFA0CAFF),
      onTertiary: const Color(0xFF003259),
      error: const Color(0xFFFFB4AB),
      onError: const Color(0xFF690005),
      errorContainer: const Color(0xFF93000A),
      onErrorContainer: const Color(0xFFFFDAD6),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkOnSurface,
      surfaceContainerLowest: AppColors.darkSurfaceLowest,
      surfaceContainerLow: AppColors.darkSurfaceLow,
      surfaceContainer: AppColors.darkSurfaceContainer,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkSurface,
      cardTheme: CardThemeData(
        color: AppColors.darkSurfaceLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.darkOutlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand.primaryContainerColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
