import 'package:flutter/material.dart';

import '../../app_routes.dart';
import '../../screens/menu_page.dart';
import 'r_navbar.dart';

/// Centralizza la navigazione della RNavBar tra le schermate principali
/// dell'area studente, cosi ogni schermata resta coerente con le altre.
void handleRNavTap(BuildContext context, RNavTab? current, RNavTab tapped) {
  if (tapped == current) return;

  switch (tapped) {
    case RNavTab.home:
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
      break;
    case RNavTab.appelli:
      Navigator.pushReplacementNamed(context, AppRoutes.listaAppelliStudent);
      break;
    case RNavTab.libretto:
      Navigator.pushReplacementNamed(context, AppRoutes.carrerStudent);
      break;
    case RNavTab.tessera:
      Navigator.pushReplacementNamed(context, AppRoutes.qrCodePage);
      break;
    case RNavTab.menu:
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MenuPage()),
      );
      break;
  }
}
