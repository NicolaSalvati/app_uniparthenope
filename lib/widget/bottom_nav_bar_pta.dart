import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:appuniparthenope/widget/navbar_shell.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Barra di navigazione inferiore per il personale tecnico-amministrativo.
///
/// Tre voci: Home, Biblioteca e Menu. L'uscita dall'account sta nel
/// pannello Menu, cosi' non puo' essere toccata per errore.
class BottomNavBarPTAComponent extends StatelessWidget {
  const BottomNavBarPTAComponent({super.key});

  @override
  Widget build(BuildContext context) {
    return NavbarShell(
      voci: [
        NavbarVoce(
          etichetta: 'Home',
          iconaInattiva: Icons.home_outlined,
          iconaAttiva: Icons.home_rounded,
          rotte: const ['/homePTA'],
          onTap: () => _sostituisciRotta(context, '/homePTA'),
        ),
        NavbarVoce(
          etichetta: 'Biblioteca',
          iconaInattiva: Icons.local_library_outlined,
          iconaAttiva: Icons.local_library_rounded,
          rotte: const [
            '/libraryPage',
            '/registrationLibrary',
            '/viewAllAccessLibrary',
          ],
          onTap: () => _apriRotta(context, '/libraryPage'),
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

  /// Pannello con le funzioni secondarie del personale
  void _apriMenu(BuildContext context) {
    final contestoPagina = context;
    mostraMenuNavbar(
      context: contestoPagina,
      voci: [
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
            // Svuota le prenotazioni in memoria prima dell'uscita
            Provider.of<ExamDataProvider>(contestoPagina, listen: false)
                .clearReservations();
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
