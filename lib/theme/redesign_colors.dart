import 'package:appuniparthenope/main.dart';
import 'package:flutter/material.dart';

/// Palette del redesign 2026, allineata 1:1 alle variabili CSS del mockup
/// approvato (`all-screen.html`). Non toccare i valori senza aggiornare
/// anche il mockup di riferimento.
///
/// Getter invece di `static const` (stesso pattern di `AppColors` in
/// main.dart): dipendono da [AppTheme.isDark], stessa sintassi di chiamata.
class RColors {
  RColors._();

  static Color get ink =>
      AppTheme.isDark ? const Color(0xFFEAF0F6) : const Color(0xFF1C2B45);
  static Color get inkSoft =>
      AppTheme.isDark ? const Color(0xFF9FB0C4) : const Color(0xFF64738C);

  static Color get azzurro =>
      AppTheme.isDark ? const Color(0xFF5C97C2) : const Color(0xFF4A80A8);
  static Color get azzurroDeep =>
      AppTheme.isDark ? const Color(0xFF2A6690) : const Color(0xFF1B4D72);
  static Color get azzurroPale =>
      AppTheme.isDark ? const Color(0xFF16283A) : const Color(0xFFE4EEF6);

  static Color get parchment =>
      AppTheme.isDark ? const Color(0xFF14191C) : const Color(0xFFF7F4EE);
  static Color get card =>
      AppTheme.isDark ? const Color(0xFF1B2226) : const Color(0xFFFFFFFF);

  static Color get gold =>
      AppTheme.isDark ? const Color(0xFFD0A566) : const Color(0xFFBE8F44);
  static Color get goldSoft =>
      AppTheme.isDark ? const Color(0xFF4A3D24) : const Color(0xFFE8D6B0);
  static Color get goldPale =>
      AppTheme.isDark ? const Color(0xFF2E2718) : const Color(0xFFF3E9D3);

  static Color get sage =>
      AppTheme.isDark ? const Color(0xFF5FA37D) : const Color(0xFF3F7A5C);
  static Color get sageSoft =>
      AppTheme.isDark ? const Color(0xFF16332A) : const Color(0xFFDFEAE3);

  static Color get line =>
      AppTheme.isDark ? const Color(0xFF2C2A22) : const Color(0xFFEAE4D6);

  // Non presenti nel :root del mockup ma referenziate (stato "Cessato"):
  // coppia coerente con la palette (rosso corallo caldo).
  static Color get coral =>
      AppTheme.isDark ? const Color(0xFFD97355) : const Color(0xFFB3492F);
  static Color get coralSoft =>
      AppTheme.isDark ? const Color(0xFF3A241F) : const Color(0xFFF3DED8);

  static List<BoxShadow> get shadow => AppTheme.isDark
      ? const [
          BoxShadow(color: Color(0x14FFFFFF), blurRadius: 4, offset: Offset(0, 2)),
          BoxShadow(
            color: Color(0x1FFFFFFF),
            blurRadius: 34,
            offset: Offset(0, 18),
            spreadRadius: -18,
          ),
        ]
      : const [
          BoxShadow(color: Color(0x0D173F60), blurRadius: 4, offset: Offset(0, 2)),
          BoxShadow(
            color: Color(0x4D173F60),
            blurRadius: 34,
            offset: Offset(0, 18),
            spreadRadius: -16,
          ),
        ];

  static LinearGradient get heroGradient => LinearGradient(
        begin: const Alignment(-0.3, -1),
        end: const Alignment(0.3, 1),
        colors: [azzurroDeep, azzurro],
      );

  static LinearGradient get goldBar => LinearGradient(
        colors: [
          gold,
          AppTheme.isDark ? const Color(0xFFB08A4E) : const Color(0xFFD6B372),
        ],
      );
}
