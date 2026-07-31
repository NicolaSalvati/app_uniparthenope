import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Barra di navigazione dell'area docente: stessa estetica/logica della
/// navbar studente (vetro, tab evidenziata per rotta reale, stack ripulito
/// ad ogni cambio tab), con le voci proprie del docente.
class ProfessorNavBarComponent extends StatelessWidget {
  const ProfessorNavBarComponent({super.key});

  static const double barHeight = 88;

  static List<_ProfNavItem> _items(BuildContext context) {
    final t = AppLocalizations.of(context).translate;
    return <_ProfNavItem>[
      _ProfNavItem(Icons.home_rounded, t('nav_home')),
      _ProfNavItem(Icons.meeting_room_outlined, t('classroom')),
      _ProfNavItem(Icons.menu_book_outlined, t('courses_prof')),
      _ProfNavItem(Icons.event_outlined, t('events')),
      _ProfNavItem(Icons.menu_rounded, t('menu')),
    ];
  }

  static const _routes = [
    '/homeProfessor',
    '/auleProfessor',
    '/corsiProfessor',
    '/eventiProfessor',
  ];

  @override
  Widget build(BuildContext context) {
    final rottaAttuale = ModalRoute.of(context)?.settings.name;
    final indiceAttivo = _routes.indexOf(rottaAttuale ?? '');
    final items = _items(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: StudentGlass(
        radius: 30,
        child: Container(
          height: barHeight,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .30),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: .45)),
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
            children: List.generate(items.length, (index) {
              final selected = indiceAttivo == index;
              final item = items[index];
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
    if (index == 4) {
      _showProfessorMenu(context);
      return;
    }
    final route = _routes[index];
    if (ModalRoute.of(context)?.settings.name == route) return;
    if (index == 0) {
      Navigator.pushNamedAndRemoveUntil(context, route, (r) => false);
    } else {
      // Stesso fix della navbar studente: si tiene solo la home sotto,
      // cosi' la freccia indietro da ogni tab torna sempre li'.
      Navigator.pushNamedAndRemoveUntil(
          context, route, ModalRoute.withName('/homeProfessor'));
    }
  }

  void _showProfessorMenu(BuildContext context) => showProfessorMenu(context);
}

/// Riapre il pannello "Menu" dopo essere usciti da un sottomenu.
void professorBackToMenu(BuildContext context) {
  final navigator = Navigator.of(context);
  final menuContext = navigator.context;
  if (navigator.canPop()) {
    navigator.pop();
  } else {
    navigator.pushNamedAndRemoveUntil('/homeProfessor', (r) => false);
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    showProfessorMenu(menuContext);
  });
}

/// Pannello menu del docente: stesso linguaggio visivo del menu studente.
void showProfessorMenu(BuildContext context) {
  final pageContext = context;
  final auth = context.read<AuthProvider>();
  final user = auth.authenticatedUser?.user;
  final fullName =
      toCamelCase('${user?.firstName ?? ''} ${user?.lastName ?? ''}'.trim());
  final docenteId = user?.docenteId?.toString() ?? user?.id?.toString() ?? '—';

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0x8016283D),
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: .62,
      child: Container(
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
                StudentCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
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
                                  ? AppLocalizations.of(context)
                                      .translate('professor_fallback')
                                  : fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: displayStyle(
                                  size: 14, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${AppLocalizations.of(context).translate('profid')} $docenteId',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkSoft,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                StudentListCard(children: [
                  // Come nel menu studente: il profilo personale in cima.
                  StudentRow(
                    leading: _menuIcon(Icons.person_outline_rounded),
                    title: AppLocalizations.of(context)
                        .translate('menu_personal_profile'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamed(pageContext, '/profileProfessor');
                    },
                    trailing: Icon(Icons.chevron_right_rounded,
                        size: 17, color: AppColors.inkFaint),
                  ),
                  StudentRow(
                    leading: _menuIcon(Icons.contact_page_outlined),
                    title: AppLocalizations.of(context)
                        .translate('menu_professor_card'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamed(pageContext, '/qrCodeProfessor');
                    },
                    trailing: Icon(Icons.chevron_right_rounded,
                        size: 17, color: AppColors.inkFaint),
                  ),
                  StudentRow(
                    leading: _menuIcon(Icons.meeting_room_outlined),
                    title: AppLocalizations.of(context)
                        .translate('classroom_label'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamed(pageContext, '/auleProfessor');
                    },
                    trailing: Icon(Icons.chevron_right_rounded,
                        size: 17, color: AppColors.inkFaint),
                  ),
                  StudentRow(
                    leading: _menuIcon(Icons.menu_book_outlined),
                    title: AppLocalizations.of(context)
                        .translate('courses_prof_label'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamed(pageContext, '/corsiProfessor');
                    },
                    trailing: Icon(Icons.chevron_right_rounded,
                        size: 17, color: AppColors.inkFaint),
                  ),
                  StudentRow(
                    leading: _menuIcon(Icons.event_outlined),
                    title: AppLocalizations.of(context)
                        .translate('menu_prof_events'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.pushNamed(pageContext, '/eventiProfessor');
                    },
                    trailing: Icon(Icons.chevron_right_rounded,
                        size: 17, color: AppColors.inkFaint),
                  ),
                ]),
                const SizedBox(height: 22),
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
                    label: Text(
                        AppLocalizations.of(context)
                            .translate('menu_logout'),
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

Widget _menuIcon(IconData icon) => Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryPaleColor,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: 16, color: AppColors.primaryDarkColor),
    );

class _ProfNavItem {
  final IconData icon;
  final String label;
  const _ProfNavItem(this.icon, this.label);
}
