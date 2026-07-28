import 'dart:async';

import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/weather_function.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:appuniparthenope/widget/navbar_shell.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Barra di navigazione inferiore per gli studenti.
///
/// Cinque voci: Home, Esami, Libretto, Tessera e Menu. Il design e la
/// logica di evidenziazione (basata sulla route corrente) sono in
/// navbar_shell.dart e sono identici su iOS e Android.
///
/// La navigazione e' immediata: i caricamenti dati partono in parallelo
/// con unawaited() e le pagine si popolano all'arrivo dei dati.
class BottomNavBarComponent extends StatelessWidget {
  const BottomNavBarComponent({super.key});

  @override
  Widget build(BuildContext context) {
    final utenteAutenticato =
        Provider.of<AuthProvider>(context).authenticatedUser;

    return NavbarShell(
      voci: [
        NavbarVoce(
          etichetta: 'Home',
          iconaInattiva: Icons.home_outlined,
          iconaAttiva: Icons.home_rounded,
          rotte: const ['/homePage'],
          onTap: () => _sostituisciRotta(context, '/homePage'),
        ),
        NavbarVoce(
          etichetta: 'Appelli',
          iconaInattiva: Icons.edit_calendar_outlined,
          iconaAttiva: Icons.edit_calendar_rounded,
          rotte: const [
            '/reservationStudent',
            '/listaAppelliStudent',
            '/checkappelloStudent',
          ],
          onTap: () {
            // Avvia il caricamento in parallelo e naviga subito
            unawaited(StudentUtils.allReservationStudent(
                context, utenteAutenticato!.user));
            _apriRotta(context, '/reservationStudent');
          },
        ),
        NavbarVoce(
          etichetta: 'Libretto',
          iconaInattiva: Icons.school_outlined,
          iconaAttiva: Icons.school_rounded,
          rotte: const ['/carrerStudent'],
          onTap: () {
            // Avvia il caricamento in parallelo e naviga subito
            unawaited(StudentUtils.fetchDataAndUpdateStats(
                context, utenteAutenticato!.user));
            _apriRotta(context, '/carrerStudent');
          },
        ),
        NavbarVoce(
          etichetta: 'Tessera',
          iconaInattiva: Icons.badge_outlined,
          iconaAttiva: Icons.badge_rounded,
          rotte: const ['/qrCodePage'],
          onTap: () => _apriRotta(context, '/qrCodePage'),
        ),
        NavbarVoce(
          etichetta: 'Menu',
          iconaInattiva: Icons.menu_rounded,
          iconaAttiva: Icons.menu_rounded,
          eMenu: true,
          onTap: () => _apriMenu(context, utenteAutenticato),
        ),
      ],
    );
  }

  /// Pannello con le funzioni secondarie dello studente
  void _apriMenu(BuildContext context, dynamic utenteAutenticato) {
    final contestoPagina = context;
    mostraMenuNavbar(
      context: contestoPagina,
      voci: [
        MenuVoce(
          icona: Icons.menu_book_rounded,
          etichetta: 'Corsi',
          onTap: () {
            unawaited(StudentUtils.allCourseStudent(
                contestoPagina, utenteAutenticato.user));
            unawaited(StudentUtils.allReservationStudent(
                contestoPagina, utenteAutenticato.user));
            _apriRotta(contestoPagina, '/courseStudent');
          },
        ),
        MenuVoce(
          icona: Icons.account_balance_rounded,
          etichetta: 'Tasse universitarie',
          onTap: () {
            StudentUtils.taxesStudent(
                contestoPagina, utenteAutenticato.user);
            _apriRotta(contestoPagina, '/feesStudent');
          },
        ),
        MenuVoce(
          icona: Icons.wb_sunny_rounded,
          etichetta: 'Meteo sedi',
          onTap: () {
            WeatherFunctions.getWeather(contestoPagina);
            _apriRotta(contestoPagina, '/watherPage');
          },
        ),
        MenuVoce(
          icona: Icons.info_outline_rounded,
          etichetta: 'Informazioni sull\'app',
          onTap: () => _apriRotta(contestoPagina, '/infoAppPage'),
        ),
        MenuVoce(
          icona: Icons.logout_rounded,
          etichetta: 'Esci',
          eUscita: true,
          onTap: () {
            showDialog(
              context: contestoPagina,
              builder: (_) => const LogoutConfirmationDialog(),
            );
          },
        ),
      ],
    );
  }

  /// Apre la rotta solo se non e' gia' quella corrente
  void _apriRotta(BuildContext context, String rotta) {
    if (ModalRoute.of(context)?.settings.name == rotta) return;
    Navigator.pushNamed(context, rotta);
  }

  /// Sostituisce la rotta corrente (usato per la Home)
  void _sostituisciRotta(BuildContext context, String rotta) {
    if (ModalRoute.of(context)?.settings.name == rotta) return;
    Navigator.pushReplacementNamed(context, rotta);
  }
}
