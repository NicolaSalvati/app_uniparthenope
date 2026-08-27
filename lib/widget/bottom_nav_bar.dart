import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appuniparthenope/widget/native_tab_bar.dart';
import 'package:appuniparthenope/widget/student_shell.dart';

/// Barra di navigazione principale dell'area studente. Su iOS e' la tab bar
/// nativa (Liquid Glass di sistema), altrove la replica Flutter: vedi
/// `NativeTabBar`.
class BottomNavBarComponent extends StatelessWidget {
  const BottomNavBarComponent({super.key}) : _perShell = false;

  /// Costruttore usato SOLO da [StudentShell]: e' l'unica istanza che
  /// disegna davvero la barra nell'area studente. Tutte le altre, quando
  /// si trovano dentro la shell, si azzerano (vedi [build]) per evitare
  /// due platform view native vive insieme.
  const BottomNavBarComponent.perShell({super.key}) : _perShell = true;

  final bool _perShell;

  /// Ingombro reale della capsula (58) + il margine inferiore (12).
  static const double barHeight = 70;

  /// Simboli SF per la tab bar nativa iOS, uno per voce, nello stesso ordine
  /// di [_icons].
  static const _sfSymbols = [
    'house.fill',
    'calendar',
    'graduationcap.fill',
    'person.text.rectangle.fill',
    'line.3.horizontal',
  ];
  static const _icons = [
    Icons.home_rounded,
    Icons.calendar_month_outlined,
    Icons.school_outlined,
    Icons.contact_page_outlined,
    Icons.menu_rounded,
  ];
  static const _labelKeys = [
    'nav_home',
    'nav_exams',
    'nav_transcript',
    'nav_card',
    'nav_menu',
  ];

  List<_StudentNavItem> _items(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return List.generate(
      _icons.length,
      (i) => _StudentNavItem(_icons[i], loc.translate(_labelKeys[i])),
    );
  }

  /// Rotte associate a ciascuna tab (le stesse di [_open]): usate per capire
  /// quale icona evidenziare guardando la rotta VERA in cui ci si trova,
  /// non una variabile aggiornata a mano da ogni schermata (che una pagina
  /// su tre si dimenticava di chiamare, lasciando l'icona sbagliata attiva).
  static const _routes = [
    '/homePage',
    '/listaAppelliStudent',
    '/carrerStudent',
    '/qrCodePage',
    '/menuStudent',
  ];

  /// Ultima tab riconosciuta. Nelle sottopagine (aperte dal menu o dalla
  /// home) la rotta non e' una tab: prima non si accendeva nulla e non si
  /// capiva piu' dove si fosse. Ora la voce resta accesa, fissa.
  static int _ultimaTab = 0;

  @override
  Widget build(BuildContext context) {
    final shell = StudentShellScope.maybeOf(context);

    // Dentro la shell la barra e' gia' disegnata una volta sola dalla shell
    // stessa: le copie che le pagine si portano dietro spariscono. Prima
    // ogni schermata ne creava una propria, quindi durante ogni cambio tab
    // c'erano due UITabBar native da comporre insieme.
    if (shell != null && !_perShell) return const SizedBox.shrink();

    final int indiceAttivo;
    if (_perShell) {
      // La barra della shell segue l'indice della shell: nessuna deduzione
      // dalla rotta, perche' la rotta non cambia piu' cambiando tab.
      indiceAttivo = shell?.indice ?? _ultimaTab;
      _ultimaTab = indiceAttivo;
    } else {
      // Sottopagine (profilo, cambio carriera, student card, piano dei corsi
      // ...): aperte SOPRA la shell, che resta viva sotto. La voce accesa e'
      // quella della tab da cui si e' partiti, che la shell conosce
      // esattamente: dedurla dalla rotta della sottopagina non funzionava,
      // perche' quella rotta non e' una tab e restava accesa una voce a caso
      // (l'ultima vista da QUESTA istanza di barra, appena creata).
      final daRotta = _routes.indexOf(ModalRoute.of(context)?.settings.name ?? '');
      final daShell = StudentShell.corrente?.indice;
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
      // Accento della tab bar: l'azzurro dedicato, lo stesso che usa la
      // barra dei docenti. (Il blu della home, piu' scuro, per ora non si
      // applica qui.)
      tint: kNavBarBlue,
    );
  }

  void _open(BuildContext context, int index) {
    final navigation = context.read<BottomNavBarProvider>();

    // Percorso normale dell'area studente: nessun push, nessuna
    // transizione, nessuna pagina ricostruita. Si scambia solo quale delle
    // cinque schermate gia' vive e' visibile: cambio istantaneo, scroll e
    // dati conservati, barra ferma.
    if (apriTabStudente(context, StudentShell.rotteTab[index])) {
      navigation.updateIndex(index);
      return;
    }

    if (index == 4) {
      // Il menu non e' piu' un pannello a comparsa: e' una pagina vera.
      if (ModalRoute.of(context)?.settings.name == '/menuStudent') return;
      Navigator.pushNamedAndRemoveUntil(
          context, '/menuStudent', ModalRoute.withName('/homePage'));
      return;
    }
    navigation.updateIndex(index);
    const routes = [
      '/homePage',
      '/listaAppelliStudent',
      '/carrerStudent',
      '/qrCodePage'
    ];
    final route = routes[index];
    if (ModalRoute.of(context)?.settings.name == route) return;
    if (index == 0) {
      Navigator.pushNamedAndRemoveUntil(context, route, (r) => false);
    } else {
      // Fix: passare da una tab all'altra con pushNamed semplice accumulava
      // schermate sullo stack senza mai pulirlo (Home -> Appelli -> Libretto
      // -> Tessera -> ...): la freccia indietro tornava alla tab precedente
      // invece che alla home. Si tiene solo la home sotto, si toglie tutto
      // il resto, poi si spinge la tab scelta: indietro torna sempre lì.
      Navigator.pushNamedAndRemoveUntil(
          context, route, ModalRoute.withName('/homePage'));
    }
  }

}

/// Torna alla pagina "Menu" dopo essere usciti da un sottomenu.
void studentBackToMenu(BuildContext context) {
  if (apriTabStudente(context, '/menuStudent')) return;
  Navigator.pushNamedAndRemoveUntil(
      context, '/menuStudent', ModalRoute.withName('/homePage'));
}

class _StudentNavItem {
  final IconData icon;
  final String label;
  const _StudentNavItem(this.icon, this.label);
}

