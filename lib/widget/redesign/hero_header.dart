import 'package:flutter/material.dart';

import '../../theme/redesign_colors.dart';
import '../../theme/redesign_text.dart';
import 'skyline_painter.dart';

/// Header a gradiente istituzionale condiviso da Home / Libretto / Bacheca,
/// con skyline in filigrana, eyebrow e titolo Fraunces.
class RHeroHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final Widget? trailing;
  final Widget? child;
  final double bottomSpace;
  final EdgeInsets padding;

  /// Se impostato, mostra una freccia indietro in alto a sinistra,
  /// sopra l'eyebrow — come nel mockup (`.back`).
  final VoidCallback? onBack;

  const RHeroHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
    this.child,
    this.bottomSpace = 34,
    this.padding = const EdgeInsets.fromLTRB(24, 0, 24, 0),
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: const BoxDecoration(gradient: RColors.heroGradient),
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 110,
            child: CustomPaint(
              painter: SkylinePainter(),
              size: Size(double.infinity, 110),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (onBack != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 2),
                      child: InkWell(
                        onTap: onBack,
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: onBack != null ? 4 : 18),
                            Text(eyebrow, style: RText.eyebrow()),
                            const SizedBox(height: 4),
                            Text(title, style: RText.heroTitle()),
                          ],
                        ),
                      ),
                      if (trailing != null) trailing!,
                    ],
                  ),
                  if (child != null) child!,
                  SizedBox(height: bottomSpace),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
