import 'package:flutter/material.dart';

/// Palette del redesign 2026, allineata 1:1 alle variabili CSS del mockup
/// approvato (`all-screen.html`). Non toccare i valori senza aggiornare
/// anche il mockup di riferimento.
class RColors {
  RColors._();

  static const Color ink = Color(0xFF1C2B45);
  static const Color inkSoft = Color(0xFF64738C);

  static const Color azzurro = Color(0xFF4A80A8);
  static const Color azzurroDeep = Color(0xFF1B4D72);
  static const Color azzurroPale = Color(0xFFE4EEF6);

  static const Color parchment = Color(0xFFF7F4EE);
  static const Color card = Color(0xFFFFFFFF);

  static const Color gold = Color(0xFFBE8F44);
  static const Color goldSoft = Color(0xFFE8D6B0);
  static const Color goldPale = Color(0xFFF3E9D3);

  static const Color sage = Color(0xFF3F7A5C);
  static const Color sageSoft = Color(0xFFDFEAE3);

  static const Color line = Color(0xFFEAE4D6);

  // Non presenti nel :root del mockup ma referenziate (stato "Cessato"):
  // coppia coerente con la palette (rosso corallo caldo).
  static const Color coral = Color(0xFFB3492F);
  static const Color coralSoft = Color(0xFFF3DED8);

  static const shadow = [
    BoxShadow(
      color: Color(0x0D173F60),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x4D173F60),
      blurRadius: 34,
      offset: Offset(0, 18),
      spreadRadius: -16,
    ),
  ];

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment(-0.3, -1),
    end: Alignment(0.3, 1),
    colors: [azzurroDeep, azzurro],
  );

  static const LinearGradient goldBar = LinearGradient(
    colors: [gold, Color(0xFFD6B372)],
  );
}
