import 'package:flutter/material.dart';
import 'bottom_nav_bar.dart';

/// Il prototipo richiede dimensioni identiche su iOS e Android.
/// Usa quindi lo stesso dock studente 390×844 su entrambe le piattaforme.
class BottomNavBarLiquidGlassComponent extends StatelessWidget {
  const BottomNavBarLiquidGlassComponent({super.key});
  @override
  Widget build(BuildContext context) => const BottomNavBarComponent();
}
