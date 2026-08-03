import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_shell.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:appuniparthenope/widget/settings_panel.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Pagina "Menu" dell'area studente: stesso identico contenuto del pannello
/// a comparsa che sostituisce (card profilo, gruppi di voci, logout), solo
/// servito come schermata vera invece che come bottom sheet. Le voci fanno
/// le stesse identiche navigazioni di prima, senza il `Navigator.pop` del
/// foglio.
class StudentMenuPage extends StatelessWidget {
  const StudentMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pageContext = context;
    final loc = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();
    final user = auth.authenticatedUser?.user;
    final career = auth.selectedCareer;
    final careers = user?.trattiCarriera ?? const [];
    final fullName =
        toCamelCase('${user?.firstName ?? ''} ${user?.lastName ?? ''}'.trim());
    final matricola = career?['matricola']?.toString() ?? '—';
    final course = career?['cdsDes']?.toString() ?? '';

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            BottomNavBarComponent.barHeight +
                MediaQuery.paddingOf(context).bottom +
                30,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titolo a sinistra, ingranaggio a destra: da li' scende il
              // pannello impostazioni.
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        loc.translate('nav_menu'),
                        style: displayStyle(size: 26, weight: FontWeight.w800),
                      ),
                    ),
                    const SettingsButton(),
                  ],
                ),
              ),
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
                            style:
                                displayStyle(size: 14, weight: FontWeight.w700),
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
                        onTap: () => Navigator.pushNamedAndRemoveUntil(
                            pageContext,
                            '/careerSelector',
                            ModalRoute.withName('/homePage')),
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
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/profileStudent', ModalRoute.withName('/homePage'));
                }),
                // La voce c'e' SEMPRE: prima compariva solo con piu' di una
                // carriera, quindi con una sola carriera (o con l'elenco non
                // ancora arrivato dal server) spariva del tutto e non si
                // riusciva piu' ad aprire la schermata delle carriere.
                _MenuEntry(
                    Icons.school_outlined, loc.translate('menu_change_career'),
                    () {
                    Navigator.pushNamedAndRemoveUntil(pageContext,
                        '/careerSelector', ModalRoute.withName('/homePage'));
                  }),
                _MenuEntry(
                    Icons.badge_outlined, loc.translate('menu_student_card'),
                    () {
                  // La tessera e' una tab della shell: si accende, non si
                  // apre come pagina nuova sopra il menu.
                  if (apriTabStudente(pageContext, '/qrCodePage')) return;
                  Navigator.pushNamedAndRemoveUntil(
                      pageContext, '/qrCodePage', ModalRoute.withName('/homePage'));
                }),
                _MenuEntry(
                    Icons.menu_book_outlined, loc.translate('menu_course_plan'),
                    () {
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/courseStudent', ModalRoute.withName('/homePage'));
                }),
                // Icona tasse nello stesso blu delle altre voci.
                _MenuEntry(Icons.euro_rounded, loc.translate('menu_fees'), () {
                  Navigator.pushNamedAndRemoveUntil(
                      pageContext, '/feesStudent', ModalRoute.withName('/homePage'));
                }),
                _MenuEntry(Icons.calendar_month_outlined,
                    loc.translate('menu_reservations'), () {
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
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/campusServices', ModalRoute.withName('/homePage'));
                }),
                _MenuEntry(Icons.cloud_outlined, loc.translate('menu_weather'),
                    () {
                  Navigator.pushNamedAndRemoveUntil(
                      pageContext, '/watherPage', ModalRoute.withName('/homePage'));
                }),
                _MenuEntry(
                    Icons.info_outline_rounded, loc.translate('menu_info'), () {
                  Navigator.pushNamedAndRemoveUntil(
                      pageContext, '/infoAppPage', ModalRoute.withName('/homePage'));
                }),
              ]),
              // "Esci dall'account" resta qui nel menu, in fondo alla lista:
              // e' dove l'utente lo cerca.
              const SizedBox(height: 34),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kDangerColor,
                    backgroundColor: kDangerPale,
                    side: BorderSide(
                        color: kDangerColor.withValues(alpha: .30)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => showDialog(
                    context: pageContext,
                    builder: (_) => const LogoutConfirmationDialog(),
                  ),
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
    );
  }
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
