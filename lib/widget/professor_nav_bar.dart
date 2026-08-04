import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appuniparthenope/widget/native_tab_bar.dart';
import 'package:appuniparthenope/widget/professor_shell.dart';

/// Barra di navigazione dell'area docente: stessa architettura della navbar
/// studente (vedi `bottom_nav_bar.dart`) — su iOS e' la tab bar nativa
/// (Liquid Glass di sistema), unica e persistente dentro [ProfessorShell].
class ProfessorNavBarComponent extends StatelessWidget {
  const ProfessorNavBarComponent({super.key}) : _perShell = false;

  /// Costruttore usato SOLO da [ProfessorShell]: e' l'unica istanza che
  /// disegna davvero la barra nell'area docente.
  const ProfessorNavBarComponent.perShell({super.key}) : _perShell = true;

  final bool _perShell;

  static const double barHeight = 70;

  /// Ordine voci: Home, Appelli (priorita' rispetto alle Aule), Corsi, Aule,
  /// Menu. Gli Eventi restano raggiungibili dal Menu, non sono piu' una tab.
  static List<_ProfNavItem> _items(BuildContext context) {
    final t = AppLocalizations.of(context).translate;
    return <_ProfNavItem>[
      _ProfNavItem(Icons.home_rounded, t('nav_home')),
      _ProfNavItem(Icons.calendar_month_outlined, t('exam_sessions')),
      _ProfNavItem(Icons.menu_book_outlined, t('courses_prof')),
      _ProfNavItem(Icons.meeting_room_outlined, t('classroom')),
      _ProfNavItem(Icons.menu_rounded, t('menu')),
    ];
  }

  /// Simboli SF per la tab bar nativa iOS, stesso ordine di [_items].
  static const _sfSymbols = [
    'house.fill',
    'calendar',
    'book.closed.fill',
    'door.left.hand.open',
    'line.3.horizontal',
  ];

  static const _routes = ProfessorShell.rotteTab;

  /// Ultima tab riconosciuta: come nella navbar studente, resta accesa
  /// nelle sottopagine che non sono una tab (es. Eventi, Tessera).
  static int _ultimaTab = 0;

  @override
  Widget build(BuildContext context) {
    final shell = ProfessorShellScope.maybeOf(context);

    if (shell != null && !_perShell) return const SizedBox.shrink();

    final int indiceAttivo;
    if (_perShell) {
      indiceAttivo = shell?.indice ?? _ultimaTab;
      _ultimaTab = indiceAttivo;
    } else {
      // Sottopagine aperte SOPRA la shell (profilo, laureandi, dettaglio
      // aula ...): la loro rotta non e' una tab, quindi la voce accesa e'
      // quella della tab da cui si e' partiti, che la shell conosce con
      // certezza. Senza questo restava accesa una voce a caso.
      final daRotta =
          _routes.indexOf(ModalRoute.of(context)?.settings.name ?? '');
      final daShell = ProfessorShell.corrente?.indice;
      indiceAttivo = daRotta >= 0 ? daRotta : (daShell ?? _ultimaTab);
      _ultimaTab = indiceAttivo;
    }
    final voci = _items(context);
    return NativeTabBar(
      items: [
        for (var i = 0; i < voci.length; i++)
          NavTabSpec(
            iconName: _sfSymbols[i],
            icon: voci[i].icon,
            label: voci[i].label,
          ),
      ],
      currentIndex: indiceAttivo,
      onTap: (index) => _open(context, index),
      tint: kNavBarBlue,
    );
  }

  void _open(BuildContext context, int index) {
    final navigation = context.read<BottomNavBarProvider>();

    if (apriTabProfessor(context, _routes[index])) {
      navigation.updateIndex(index);
      return;
    }

    final route = _routes[index];
    if (ModalRoute.of(context)?.settings.name == route) return;
    navigation.updateIndex(index);
    if (index == 0) {
      Navigator.pushNamedAndRemoveUntil(context, route, (r) => false);
    } else {
      Navigator.pushNamedAndRemoveUntil(
          context, route, ModalRoute.withName('/homeProfessor'));
    }
  }
}

/// Torna alla pagina "Menu" dopo essere usciti da un sottomenu.
void professorBackToMenu(BuildContext context) {
  if (apriTabProfessor(context, '/menuProfessor')) return;
  Navigator.pushNamedAndRemoveUntil(
      context, '/menuProfessor', ModalRoute.withName('/homeProfessor'));
}

class _ProfNavItem {
  final IconData icon;
  final String label;
  const _ProfNavItem(this.icon, this.label);
}
