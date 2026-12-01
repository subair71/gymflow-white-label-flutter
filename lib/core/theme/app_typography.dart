import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  AppTypography._();

  static TextStyle displayLg(Color color) => GoogleFonts.wixMadeforDisplay(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 36 / 30,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle headlineMd(Color color) => GoogleFonts.wixMadeforDisplay(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        letterSpacing: -0.15,
        color: color,
      );

  static TextStyle titleLg(Color color) => GoogleFonts.wixMadeforDisplay(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        color: color,
      );

  static TextStyle titleMd(Color color) => GoogleFonts.instrumentSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        color: color,
      );

  static TextStyle bodyMd(Color color) => GoogleFonts.instrumentSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: color,
      );

  static TextStyle labelMd(Color color) => GoogleFonts.instrumentSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        letterSpacing: 0.25,
        color: color,
      );

  static TextStyle labelSm(Color color) => GoogleFonts.instrumentSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 14 / 11,
        letterSpacing: 0.3,
        color: color,
      );

  static TextStyle monoMd(Color color) => GoogleFonts.redHatMono(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 18 / 13,
        color: color,
      );
}
