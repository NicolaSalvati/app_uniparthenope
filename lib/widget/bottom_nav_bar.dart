import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Navbar `.navbar` del prototipo HTML: flottante in basso (bottom 22, left/right
/// 20), radius 30, vetro bianco traslucido con blur 22 e bordo bianco .7.
/// Rispetto al prototipo l'ingombro e' stato aumentato (barra piu' grande):
/// Barra di navigazione principale dell'area studente.
class BottomNavBarComponent extends StatelessWidget {
  const BottomNavBarComponent({super.key});

  static const double barHeight = 88;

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
  ];

  @override
  Widget build(BuildContext context) {
    final rottaAttuale = ModalRoute.of(context)?.settings.name;
    final indiceAttivo = _routes.indexOf(rottaAttuale ?? '');
    // La barra resta sempre fissa: e' il contenuto che sparisce sfumando
    // sotto di essa durante lo scroll.
    return SafeArea(
      top: false,
      // Barra piu' vicina al bordo inferiore dello schermo.
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: StudentGlass(
        radius: 30,
        child: Container(
          height: barHeight,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          // Vetro vero: molto piu' trasparente di prima (il contenuto sotto
          // deve leggersi attraverso), lo sheen speculare di StudentGlass
          // aggiunge la luce; un bordo quasi invisibile chiude il "blocco di
          // vetro" invece di un contorno bianco pieno.
          decoration: BoxDecoration(
            // Vetro chiaro in light, vetro scuro in dark: un vetro *bianco*
            // sopra contenuto scuro schiarisce tutto e affossa il contrasto
            // di icone/etichette inattive (grigio chiaro su vetro chiaro).
            color: (AppTheme.isDark ? Colors.black : Colors.white)
                .withValues(alpha: .30),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
                color: Colors.white.withValues(alpha: AppTheme.isDark ? .14 : .45)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDarkColor.withValues(alpha: .18),
                blurRadius: 30,
                spreadRadius: -8,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: List.generate(_items(context).length, (index) {
              final selected = indiceAttivo == index;
              final item = _items(context)[index];
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: item.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _open(context, index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: selected
                                ? LinearGradient(
                                    begin: Alignment(-0.4, -1),
                                    end: Alignment(0.4, 1),
                                    colors: [
                                      AppColors.primaryColor,
                                      AppColors.primaryDarkColor,
                                    ],
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(21),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primaryDarkColor
                                          .withValues(alpha: .5),
                                      blurRadius: 10,
                                      spreadRadius: -2,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            item.icon,
                            size: 22,
                            color: selected ? Colors.white : AppColors.inkSoft,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                            color: selected
                                ? AppColors.primaryDarkColor
                                : AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, int index) {
    final navigation = context.read<BottomNavBarProvider>();
    if (index == 4) {
      _showStudentMenu(context);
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

  /// `.menu-backdrop` + `.menu-sheet` del prototipo.
  void _showStudentMenu(BuildContext context) => showStudentMenu(context);
}

/// Riapre il pannello "Menu" dopo essere usciti da un sottomenu.
void studentBackToMenu(BuildContext context) {
  final navigator = Navigator.of(context);
  final menuContext = navigator.context;
  if (navigator.canPop()) {
    navigator.pop();
  } else {
    navigator.pushNamedAndRemoveUntil('/homePage', (r) => false);
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    showStudentMenu(menuContext);
  });
}

/// `.menu-backdrop` + `.menu-sheet` del prototipo.
void showStudentMenu(BuildContext context) {
  {
    final pageContext = context;
    final loc = AppLocalizations.of(context);
    final auth = context.read<AuthProvider>();
    final user = auth.authenticatedUser?.user;
    final career = auth.selectedCareer;
    final careers = user?.trattiCarriera ?? const [];
    final fullName =
        toCamelCase('${user?.firstName ?? ''} ${user?.lastName ?? ''}'.trim());
    final matricola = career?['matricola']?.toString() ?? '—';
    final course = career?['cdsDes']?.toString() ?? '';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0x8016283D),
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .78,
        child: Container(
          // Pannello piu' piccolo e con tutto il contenuto piu' in basso.
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
          decoration: BoxDecoration(
            color: AppColors.canvasColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.lineColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  // Card profilo compatta: lascia piu' spazio alle voci.
                  StudentCard(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        // Foto reale dello studente, come nel mockup.
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.primaryPaleColor, width: 2),
                          ),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primaryPaleColor,
                            backgroundImage:
                                studentProfileProvider(auth.profileImage),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fullName.isEmpty
                                    ? loc.translate('home_student_fallback')
                                    : fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: displayStyle(
                                    size: 14, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$matricola${course.isEmpty ? '' : ' · $course'}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.3,
                                  color: AppColors.inkSoft,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (careers.length > 1)
                          GestureDetector(
                            onTap: () {
                              Navigator.pop(sheetContext);
                              Navigator.pushNamedAndRemoveUntil(
                                  pageContext,
                                  '/careerSelector',
                                  ModalRoute.withName('/homePage'));
                            },
                            child: StudentPill(loc.translate('menu_change')),
                          ),
                      ],
                    ),
                  ),
                  _MenuLabel(loc.translate('menu_career_section')),
                  _MenuGroup(children: [
                    // Voce piu' richiesta di questo gruppo: in cima, subito
                    // dopo l'eventuale cambio carriera.
                    _MenuEntry(Icons.person_outline_rounded,
                        loc.translate('menu_personal_profile'), () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamedAndRemoveUntil(pageContext,
                          '/profileStudent', ModalRoute.withName('/homePage'));
                    }),
                    if (careers.length > 1)
                      _MenuEntry(Icons.school_outlined,
                          loc.translate('menu_change_career'), () {
                        Navigator.pop(sheetContext);
                        Navigator.pushNamedAndRemoveUntil(
                            pageContext,
                            '/careerSelector',
                            ModalRoute.withName('/homePage'));
                      }),
                    _MenuEntry(
                        Icons.badge_outlined, loc.translate('menu_student_card'), () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamedAndRemoveUntil(pageContext,
                          '/qrCodePage', ModalRoute.withName('/homePage'));
                    }),
                    _MenuEntry(Icons.menu_book_outlined,
                        loc.translate('menu_course_plan'), () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamedAndRemoveUntil(pageContext,
                          '/courseStudent', ModalRoute.withName('/homePage'));
                    }),
                    // Icona tasse nello stesso blu delle altre voci.
                    _MenuEntry(Icons.euro_rounded, loc.translate('menu_fees'), () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamedAndRemoveUntil(pageContext,
                          '/feesStudent', ModalRoute.withName('/homePage'));
                    }),
                    _MenuEntry(Icons.calendar_month_outlined,
                        loc.translate('menu_reservations'), () {
                      Navigator.pop(sheetContext);
                      // Porta alla bacheca appelli nuova, scheda "Prenotati"
                      // — non alla vecchia pagina dedicata. pushAndRemoveUntil
                      // (non push semplice) per lo stesso motivo delle altre
                      // voci: solo Home resta sotto, la freccia torna sempre lì.
                      Navigator.pushAndRemoveUntil(
                        pageContext,
                        MaterialPageRoute(
                          builder: (_) => const ListaAppelliPage(
                              filtroIniziale: FiltroAppelli.prenotati),
                        ),
                        ModalRoute.withName('/homePage'),
                      );
                    }),
                  ]),
                  _MenuLabel(loc.translate('menu_university_section')),
                  _MenuGroup(children: [
                    _MenuEntry(Icons.location_on_outlined,
                        loc.translate('menu_campus_services'), () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamedAndRemoveUntil(pageContext,
                          '/campusServices', ModalRoute.withName('/homePage'));
                    }),
                    _MenuEntry(Icons.cloud_outlined, loc.translate('menu_weather'),
                        () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamedAndRemoveUntil(pageContext,
                          '/watherPage', ModalRoute.withName('/homePage'));
                    }),
                    _MenuEntry(Icons.info_outline_rounded,
                        loc.translate('menu_info'), () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamedAndRemoveUntil(pageContext,
                          '/infoAppPage', ModalRoute.withName('/homePage'));
                    }),
                  ]),
                  const SizedBox(height: 34),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.errorColor,
                        backgroundColor: kCoralPale,
                        side: BorderSide(
                            color: AppColors.errorColor.withValues(alpha: .18)),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        showDialog(
                          context: pageContext,
                          builder: (_) => const LogoutConfirmationDialog(),
                        );
                      },
                      icon: const Icon(Icons.logout_rounded, size: 17),
                      label: Text(loc.translate('menu_logout'),
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentNavItem {
  final IconData icon;
  final String label;
  const _StudentNavItem(this.icon, this.label);
}

class _MenuLabel extends StatelessWidget {
  final String text;
  const _MenuLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
            color: AppColors.inkFaint,
          ),
        ),
      );
}

class _MenuGroup extends StatelessWidget {
  final List<Widget> children;
  const _MenuGroup({required this.children});

  @override
  Widget build(BuildContext context) => StudentListCard(children: children);
}

class _MenuEntry extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _MenuEntry(this.icon, this.title, this.onTap);

  @override
  Widget build(BuildContext context) => StudentRow(
        onTap: onTap,
        // Icone piu' piccole e discrete: 30px con glifo 16.
        leading: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primaryPaleColor,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: AppColors.primaryDarkColor),
        ),
        title: title,
        trailing: Icon(Icons.chevron_right_rounded,
            size: 17, color: AppColors.inkFaint),
      );
}
