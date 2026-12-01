import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Semantic colors (locked across all white-label tenants)
  static const success = Color(0xFF15803D);
  static const onSuccess = Color(0xFFFFFFFF);
  static const successContainer = Color(0xFFDCFCE7);
  static const onSuccessContainer = Color(0xFF14532D);

  static const warning = Color(0xFFB45309);
  static const onWarning = Color(0xFFFFFFFF);
  static const warningContainer = Color(0xFFFEF3C7);
  static const onWarningContainer = Color(0xFF78350F);

  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onErrorContainer = Color(0xFF93000A);

  // Light surface tokens
  static const lightSurface = Color(0xFFF8F9FF);
  static const lightSurfaceLowest = Color(0xFFFFFFFF);
  static const lightSurfaceLow = Color(0xFFEFF4FF);
  static const lightSurfaceContainer = Color(0xFFE6EEFF);
  static const lightOnSurface = Color(0xFF0D1C2E);
  static const lightOutline = Color(0xFF515F74);
  static const lightOutlineVariant = Color(0xFFD5E3FC);
  static const lightSecondaryContainer = Color(0xFFD5E0F8);
  static const lightOnSecondaryContainer = Color(0xFF263143);
  static const lightInverseSurface = Color(0xFF233144);
  static const lightInverseOnSurface = Color(0xFFEAF1FF);
  static const lightTertiary = Color(0xFF00508B);

  // Dark surface tokens
  static const darkSurface = Color(0xFF051425);
  static const darkSurfaceLowest = Color(0xFF010F20);
  static const darkSurfaceLow = Color(0xFF0D1C2E);
  static const darkSurfaceContainer = Color(0xFF122032);
  static const darkOnSurface = Color(0xFFD5E3FC);
  static const darkOutline = Color(0xFF8392A8);
  static const darkOutlineVariant = Color(0xFF283648);
}
