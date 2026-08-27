import 'package:appuniparthenope/screens/teacher/appelli_professor_test_page.dart';
import 'package:appuniparthenope/screens/teacher/aule_professor_page.dart';
import 'package:appuniparthenope/screens/teacher/corsi_professor_page.dart';
import 'package:appuniparthenope/screens/teacher/home_professor.dart';
import 'package:appuniparthenope/screens/teacher/professor_menu_page.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/main.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Shell persistente dell'area docente: stessa architettura di
/// [StudentShell] (vedi `student_shell.dart`), applicata al docente.
///
/// Prima ogni schermata docente creava una propria `UiKitView` per la tab
/// bar nativa: durante il cambio schermata (push/pop) potevano restare vive
/// due `UITabBar` native insieme per la durata della transizione, e un tocco
/// in quella finestra andava alla barra sbagliata (schermata che non si
/// apre). Qui la barra e' una sola, sempre viva, e cambiare tab e' un
/// semplice `setState` sull'`IndexedStack`, senza push/pop.
class ProfessorShell extends StatefulWidget {
  const ProfessorShell({super.key, this.tabIniziale = 0});

  /// Tab mostrata alla prima apertura.
  final int tabIniziale;

  static const List<String> rotteTab = [
    '/homeProfessor',
    '/esamiProfessor',
    '/corsiProfessor',
    '/auleProfessor',
    '/menuProfessor',
  ];

  static ProfessorShellState? corrente;

  @override
  State<ProfessorShell> createState() => ProfessorShellState();
}

class ProfessorShellState extends State<ProfessorShell> {
  late int _indice = widget.tabIniziale;

  final List<Widget?> _costruite =
      List<Widget?>.filled(ProfessorShell.rotteTab.length, null);

  int get indice => _indice;

  @override
  void initState() {
    super.initState();
    ProfessorShell.corrente = this;
    _monta(_indice);
  }

  @override
  void dispose() {
    if (identical(ProfessorShell.corrente, this)) ProfessorShell.corrente = null;
    super.dispose();
  }

  void _monta(int i) {
    _costruite[i] ??= switch (i) {
      0 => const HomeProfessorPage(),
      1 => const AppelliProfessorTestPage(),
      2 => const CorsiProfessorPage(),
      3 => const AuleProfessorPage(),
      _ => const ProfessorMenuPage(),
    };
  }

  /// Passa a una tab. Nessuna navigazione, nessuna transizione: un solo
  /// `setState` che cambia quale figlio dell'IndexedStack e' visibile.
  void vaiATab(int indice) {
    if (indice < 0 || indice >= ProfessorShell.rotteTab.length) return;
    if (indice == _indice) return;
    setState(() {
      _monta(indice);
      _indice = indice;
    });
    context.read<BottomNavBarProvider>().updateIndex(indice);
  }

  @override
  Widget build(BuildContext context) {
    return ProfessorShellScope(
      stato: this,
      // L'indice viaggia come dato dello scope, non solo dentro lo stato:
      // vedi updateShouldNotify piu' sotto.
      indice: _indice,
      child: PopScope(
        canPop: _indice == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _indice != 0) vaiATab(0);
        },
        child: Scaffold(
          backgroundColor: AppColors.canvasColor,
          extendBody: true,
          body: IndexedStack(
            index: _indice,
            children: [
              for (var i = 0; i < ProfessorShell.rotteTab.length; i++)
                TickerMode(
                  enabled: i == _indice,
                  child: _costruite[i] ?? const SizedBox.shrink(),
                ),
            ],
          ),
          bottomNavigationBar: const RepaintBoundary(
            child: ProfessorNavBarComponent.perShell(),
          ),
        ),
      ),
    );
  }
}

class ProfessorShellScope extends InheritedWidget {
  const ProfessorShellScope({
    super.key,
    required this.stato,
    required this.indice,
    required super.child,
  });

  final ProfessorShellState stato;

  /// Tab attiva. Serve come dato a se': confrontare solo `stato` non basta,
  /// perche' lo State e' sempre lo stesso oggetto e cambiando tab il
  /// confronto risulterebbe "nulla e' cambiato", lasciando accesa la voce
  /// precedente (era il bug della barra studente, curato allo stesso modo).
  final int indice;

  static ProfessorShellState? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ProfessorShellScope>()
      ?.stato;

  @override
  bool updateShouldNotify(ProfessorShellScope oldWidget) =>
      oldWidget.stato != stato || oldWidget.indice != indice;
}

bool apriTabProfessor(BuildContext context, String rotta) {
  final indice = ProfessorShell.rotteTab.indexOf(rotta);
  final shell = ProfessorShell.corrente;
  if (indice < 0 || shell == null) return false;

  final navigator = Navigator.of(context);
  if (navigator.canPop()) navigator.popUntil((r) => r.isFirst);
  shell.vaiATab(indice);
  return true;
}
