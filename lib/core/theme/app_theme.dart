import '../widgets/fitness_layout.dart';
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

    return _buildTheme(
      colorScheme: colorScheme,
      brand: brand,
      isDark: false,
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

    return _buildTheme(
      colorScheme: colorScheme,
      brand: brand,
      isDark: true,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required TenantBrandConfig brand,
    required bool isDark,
  }) {
    final onSurface = colorScheme.onSurface;
    final outline = colorScheme.outline;
    final outlineVariant = colorScheme.outlineVariant;
    final cardColor =
        isDark ? AppColors.darkSurfaceLow : AppColors.lightSurfaceLowest;
    final inputFill =
        isDark ? AppColors.darkSurfaceLow : AppColors.lightSurfaceLowest;
    final buttonBg = isDark ? brand.primaryContainerColor : brand.primaryColor;

    final actionColor =
        !isDark && brand.primaryColor == forest ? volt : buttonBg;
    final actionInk =
        ThemeData.estimateBrightnessForColor(actionColor) == Brightness.light
            ? forest
            : Colors.white;
    final textTheme = TextTheme(
      displaySmall: AppTypography.displayLg(onSurface),
      headlineMedium: AppTypography.headlineMd(onSurface),
      titleLarge: AppTypography.titleLg(onSurface),
      titleMedium: AppTypography.titleMd(onSurface),
      bodyMedium: AppTypography.bodyMd(onSurface),
      labelMedium: AppTypography.labelMd(outline),
      labelSmall: AppTypography.labelSm(outline),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.titleLg(onSurface),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: outlineVariant.withValues(alpha: 0.9)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: actionColor,
          foregroundColor: actionInk,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: AppTypography.labelMd(Colors.white).copyWith(fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor: colorScheme.primary.withValues(alpha: 0.14),
        side: BorderSide(color: outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9999),
        ),
        labelStyle: AppTypography.labelMd(onSurface),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hintStyle: AppTypography.bodyMd(outline),
        prefixIconColor: outline,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppTypography.labelSm(
            selected ? colorScheme.primary : outline,
          ).copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w500);
        }),
      ),
    );
  }
}
