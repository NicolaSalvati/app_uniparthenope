import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/weather_function.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:appuniparthenope/widget/navbar_shell.dart';
import 'package:flutter/material.dart';

/// Barra di navigazione inferiore per i docenti.
///
/// Quattro voci: Home, Corsi, Aule e Menu. Stesso design e stessa logica
/// di evidenziazione (basata sulla route corrente) di navbar_shell.dart.
class BottomNavBarProfComponent extends StatelessWidget {
  const BottomNavBarProfComponent({super.key});

  @override
  Widget build(BuildContext context) {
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
          etichetta: 'Corsi',
          iconaInattiva: Icons.menu_book_outlined,
          iconaAttiva: Icons.menu_book_rounded,
          rotte: const ['/courseTeachers', '/sessAvProfCourses'],
          onTap: () => _apriRotta(context, '/courseTeachers'),
        ),
        NavbarVoce(
          etichetta: 'Aule',
          iconaInattiva: Icons.meeting_room_outlined,
          iconaAttiva: Icons.meeting_room_rounded,
          rotte: const ['/classroomTeachers'],
          onTap: () {
            // Avvia il caricamento in parallelo e naviga subito
            StudentUtils.allRooms(context);
            _apriRotta(context, '/classroomTeachers');
          },
        ),
        NavbarVoce(
          etichetta: 'Menu',
          iconaInattiva: Icons.menu_rounded,
          iconaAttiva: Icons.menu_rounded,
          eMenu: true,
          onTap: () => _apriMenu(context),
        ),
      ],
    );
  }

  /// Pannello con le funzioni secondarie del docente
  void _apriMenu(BuildContext context) {
    final contestoPagina = context;
    mostraMenuNavbar(
      context: contestoPagina,
      voci: [
        MenuVoce(
          icona: Icons.badge_rounded,
          etichetta: 'Tessera docente',
          onTap: () => _apriRotta(contestoPagina, '/qrCodePage'),
        ),
        MenuVoce(
          icona: Icons.event_rounded,
          etichetta: 'Eventi',
          onTap: () {
            StudentUtils.allEvents(contestoPagina);
            _apriRotta(contestoPagina, '/eventsTeachers');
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
