import 'package:appuniparthenope/screens/home.dart';
import 'package:appuniparthenope/screens/personal_card_page.dart';
import 'package:appuniparthenope/screens/student/career_student.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/screens/student_menu_page.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/main.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


class StudentShell extends StatefulWidget {
  const StudentShell({super.key, this.tabIniziale = 0});

  /// Tab mostrata alla prima apertura.
  final int tabIniziale;

  static const List<String> rotteTab = [
    '/homePage',
    '/listaAppelliStudent',
    '/carrerStudent',
    '/qrCodePage',
    '/menuStudent',
  ];

  static StudentShellState? corrente;

  @override
  State<StudentShell> createState() => StudentShellState();
}

class StudentShellState extends State<StudentShell> {
  late int _indice = widget.tabIniziale;

  final List<Widget?> _costruite =
      List<Widget?>.filled(StudentShell.rotteTab.length, null);

  int get indice => _indice;

  @override
  void initState() {
    super.initState();
    StudentShell.corrente = this;
    _monta(_indice);
  }

  @override
  void dispose() {
    if (identical(StudentShell.corrente, this)) StudentShell.corrente = null;
    super.dispose();
  }

  void _monta(int i) {
    _costruite[i] ??= switch (i) {
      0 => const HomePage(),
      1 => const ListaAppelliPage(),
      2 => const StudentCarrerPage(),
      3 => const PersonalCardPage(),
      _ => const StudentMenuPage(),
    };
  }

  /// Passa a una tab. Nessuna navigazione, nessuna transizione: un solo
  /// `setState` che cambia quale figlio dell'IndexedStack e' visibile.
  void vaiATab(int indice) {
    if (indice < 0 || indice >= StudentShell.rotteTab.length) return;
    if (indice == _indice) return;
    setState(() {
      _monta(indice);
      _indice = indice;
    });
    // Il provider resta allineato per il codice che lo legge ancora.
    context.read<BottomNavBarProvider>().updateIndex(indice);
  }

  @override
  Widget build(BuildContext context) {
    return StudentShellScope(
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
              for (var i = 0; i < StudentShell.rotteTab.length; i++)
                TickerMode(
                  enabled: i == _indice,
                  child: _costruite[i] ?? const SizedBox.shrink(),
                ),
            ],
          ),
          bottomNavigationBar: const RepaintBoundary(
            child: BottomNavBarComponent.perShell(),
          ),
        ),
      ),
    );
  }
}


class StudentShellScope extends InheritedWidget {
  const StudentShellScope({
    super.key,
    required this.stato,
    required this.indice,
    required super.child,
  });

  final StudentShellState stato;

  /// Tab attiva. Serve come dato a se': confrontare solo `stato` non bastava,
  /// perche' lo State e' sempre lo stesso oggetto e cambiando tab il
  /// confronto risultava "nulla e' cambiato". Risultato: la barra non veniva
  /// avvisata e restava accesa la voce precedente.
  final int indice;

  static StudentShellState? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<StudentShellScope>()
      ?.stato;

  @override
  bool updateShouldNotify(StudentShellScope oldWidget) =>
      oldWidget.stato != stato || oldWidget.indice != indice;
}


bool apriTabStudente(BuildContext context, String rotta) {
  final indice = StudentShell.rotteTab.indexOf(rotta);
  final shell = StudentShell.corrente;
  if (indice < 0 || shell == null) return false;

  final navigator = Navigator.of(context);
  if (navigator.canPop()) navigator.popUntil((r) => r.isFirst);
  shell.vaiATab(indice);
  return true;
}
