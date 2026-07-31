import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'redesign_colors.dart';

/// Stili tipografici del redesign: Fraunces (serif) per i titoli,
/// Public Sans per i testi, come nel mockup approvato.
class RText {
  RText._();

  static TextStyle fraunces({
    required double size,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
    FontStyle style = FontStyle.normal,
    double? height,
  }) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: weight,
        color: color ?? RColors.ink,
        letterSpacing: letterSpacing,
        fontStyle: style,
        height: height,
      );

  static TextStyle sans({
    required double size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.publicSans(
        fontSize: size,
        fontWeight: weight,
        color: color ?? RColors.ink,
        letterSpacing: letterSpacing,
        height: height,
      );

  static TextStyle eyebrow({Color? color}) => sans(
        size: 11,
        weight: FontWeight.w700,
        color: color ?? RColors.goldSoft,
        letterSpacing: 1.5,
      );

  static TextStyle heroTitle({Color color = Colors.white}) => fraunces(
        size: 25,
        weight: FontWeight.w600,
        color: color,
      );

  static TextStyle sectionTitle({Color? color}) => fraunces(
        size: 17,
        weight: FontWeight.w600,
        color: color ?? RColors.ink,
      );
}
