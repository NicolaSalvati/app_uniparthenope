import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/widget/custom_loading_indicator.dart';
import 'package:appuniparthenope/widget/ServicesWidget/CalendarWidget/calendar_card.dart';
import 'package:appuniparthenope/widget/alert_dialog.dart';
import 'package:appuniparthenope/widget/update_dialog.dart';
import 'package:appuniparthenope/provider/update_provider.dart';
import 'package:appuniparthenope/service/notification_service.dart';
import 'package:appuniparthenope/core/service_locator.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_localizations.dart';
import '../model/user_data_login.dart';
import '../provider/auth_provider.dart';
import '../utilityFunctions/auth_utils_function.dart';
import '../utilityFunctions/student_utils_function.dart';
import '../widget/HomeWidget/personal_home_widget.dart';
import '../widget/HomeWidget/service_user_group.dart';
import '../widget/HomeWidget/student_home_dashboard.dart';
import '../widget/bottom_nav_bar.dart';
import '../widget/bottom_nav_bar_prof.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    _loadData();
    _checkForUpdates();
    _requestNotificationPermissions();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  /// Controlla se è disponibile un aggiornamento
  Future<void> _checkForUpdates() async {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final updateProvider =
          Provider.of<UpdateProvider>(context, listen: false);
      updateProvider.checkForUpdate().then((_) {
        if (mounted && updateProvider.hasUpdate) {
          _showUpdateDialog(updateProvider);
        }
      });
    });
  }

  /// Mostra il dialog di aggiornamento
  void _showUpdateDialog(UpdateProvider updateProvider) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return UpdateDialog(
          currentVersion: updateProvider.currentVersion,
          newVersion: updateProvider.newVersion,
          releaseNotes: updateProvider.releaseNotes,
          downloadUrl: updateProvider.downloadUrl,
          onDismiss: () {
            updateProvider.reset();
          },
        );
      },
    );
  }

  /// Richiede i permessi per le notifiche
  Future<void> _requestNotificationPermissions() async {
    final notificationService = getIt<NotificationService>();
    try {
      await notificationService.requestPermissions();
    } catch (_) {
      return;
    }
  }

  Future<void> _loadData() async {
    final authenticatedUser =
        Provider.of<AuthProvider>(context, listen: false).authenticatedUser;

    AppLogger.info(
      'HOME LOAD start hasUser=${authenticatedUser != null}',
    );

    if (authenticatedUser != null) {
      if (!mounted) return;

      if (authenticatedUser.user.grpDes == 'Studenti') {
        AppLogger.info(
          'HOME LOAD role=Studenti userId=${authenticatedUser.user.userId}',
        );
        // Priorità alta: anagrafe necessaria per un render stabile.
        await StudentUtils.anagrafeUser(context, authenticatedUser.user);
        if (!mounted) return;

        // Priorità media/bassa in background: non bloccare percezione startup.
        unawaited(
          AuthUtilsFunction.userImg(context).catchError((e, stackTrace) {
            AppLogger.warning(
                'HOME LOAD user image background failure', e, stackTrace);
          }),
        );
        unawaited(
          StudentUtils.allReservationStudent(context, authenticatedUser.user)
              .catchError((e, stackTrace) {
            AppLogger.warning(
                'HOME LOAD reservations background failure', e, stackTrace);
          }),
        );
        // Carica le statistiche mostrate nel riepilogo del percorso accademico.
        unawaited(
          StudentUtils.fetchDataAndUpdateStats(context, authenticatedUser.user)
              .catchError((e, stackTrace) {
            AppLogger.warning(
                'HOME LOAD career stats background failure', e, stackTrace);
          }),
        );
        AppLogger.info('HOME LOAD studenti data completed');

        // 🔔 AUTOMATICO: Il check dei nuovi voti avviene dentro
        // StudentUtils.allExamStudent() → ExamDataProvider.setAllExamStudent()
        // che trigga automaticamente _checkAndNotifyNewGrades()
      } else if (authenticatedUser.user.grpDes == 'Docenti') {
        AppLogger.info(
          'HOME LOAD role=Docenti userId=${authenticatedUser.user.userId}',
        );
        await StudentUtils.anagrafeUser(context, authenticatedUser.user);
        if (!mounted) return;
        unawaited(
          AuthUtilsFunction.userImg(context).catchError((e, stackTrace) {
            AppLogger.warning(
                'HOME LOAD teacher image background failure', e, stackTrace);
          }),
        );
        AppLogger.info('HOME LOAD docenti data completed');
      } else {
        AppLogger.warning(
          'HOME LOAD unsupported role=${authenticatedUser.user.grpDes}',
        );
        if (!mounted) return;
        CustomAlertDialog(
          title: AppLocalizations.of(context).translate('error_anagrafic'),
          content:
              AppLocalizations.of(context).translate('error_loading_anagrafic'),
          buttonText: AppLocalizations.of(context).translate('close'),
          color: AppColors.errorColor,
        );
      }
    } else {
      AppLogger.warning('HOME LOAD aborted: authenticatedUser is null');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authenticatedUser =
        Provider.of<AuthProvider>(context).authenticatedUser;
    final profileImage = Provider.of<AuthProvider>(context).profileImage;
    final selectedCareer =
        Provider.of<AuthProvider>(context, listen: false).selectedCareer;

    if (authenticatedUser == null) {
      return Scaffold(
        body: Container(
          color: Colors.white,
        ),
      );
    }

    Future<void> profileTap() async {
      await StudentUtils.anagrafeUser(context, authenticatedUser.user);
      if (!context.mounted) return;

      if (authenticatedUser.user.grpDes == 'Studenti') {
        AuthUtilsFunction.userImg(context);
      }

      final updatedAnagrafeUser =
          Provider.of<AuthProvider>(context, listen: false).anagrafeUser;
      if (updatedAnagrafeUser != null) {
        // pushNamed (e non pushReplacement) per mantenere la Home nello stack
        // e non perdere la navbar al ritorno dal profilo.
        Navigator.pushNamed(context, '/profileStudent',
            arguments: updatedAnagrafeUser);
      } else {
        CustomLoadingIndicator(
          text: AppLocalizations.of(context).translate('loading_personal_date'),
          slowText: AppLocalizations.of(context)
              .translate('loading_personal_date_slow'),
          myColor: AppColors.primaryColor,
        );
      }
    }

    final isStudent = authenticatedUser.user.grpDes == 'Studenti';

    if (isStudent) {
      // Home studente: intestazione blu con il profilo, dati di carriera,
      // percorso accademico, prossimo appello e accesso rapido. Il layout
      // sta tutto nello schermo, quindi la navbar resta sempre visibile e
      // non serve piu' nasconderla durante lo scorrimento.
      return Scaffold(
        backgroundColor: const Color(0xFFF7F8FA),
        body: StudentHomeDashboard(
          firstName: authenticatedUser.user.firstName ?? '',
          lastName: authenticatedUser.user.lastName ?? '',
          annoCorso:
              selectedCareer?['dettaglioTratto']?['annoCorso']?.toString(),
          nomeCorso: selectedCareer?['cdsDes']?.toString(),
          matricola: selectedCareer?['matricola']?.toString(),
          statoCarriera: selectedCareer?['staStuDes']?.toString(),
          profileImage: profileImage,
          onProfileTap: profileTap,
        ),
        extendBody: false,
        bottomNavigationBar: const BottomNavBarComponent(),
      );
    }

    // Home docenti: layout a sezioni con calendario e servizi.
    return Scaffold(
      backgroundColor: Colors.white,
      body: _buildDocentiHome(
        context,
        authenticatedUser: authenticatedUser,
        profileImage: profileImage,
        onProfileTap: profileTap,
      ),
      extendBody: true,
      bottomNavigationBar: const BottomNavBarProfComponent(),
    );
  }

  Widget _buildDocentiHome(
    BuildContext context, {
    required dynamic authenticatedUser,
    required String? profileImage,
    required VoidCallback onProfileTap,
  }) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ColoredBox(
            color: Colors.white,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 58, 16, 18),
                  child: PersonalCardUser(
                    onTap: onProfileTap,
                    firstName: authenticatedUser.user.firstName ?? '',
                    lastName: authenticatedUser.user.lastName ?? '',
                    identificativoLabel:
                        '${AppLocalizations.of(context).translate('profid')}:',
                    id: authenticatedUser.user.docenteId?.toString() ?? 'N/A',
                    profileImage: profileImage,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: _HomeSectionShell(
            title: AppLocalizations.of(context).translate('calendar'),
            child: const CalendarCard(),
          ),
        ),
        SliverToBoxAdapter(
          child: _HomeSectionShell(
            title: AppLocalizations.of(context).translate('services'),
            contentTopGap: 0,
            child: ServiceGroupProfCard(
              authenticatedUser: authenticatedUser,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 96),
        ),
      ],
    );
  }
}

class _HomeSectionShell extends StatelessWidget {
  final String title;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final double contentTopGap;

  const _HomeSectionShell({
    required this.title,
    required this.child,
    this.actionLabel,
    this.onActionTap,
    this.contentTopGap = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border:
            Border.all(color: AppColors.primaryColor.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.primaryDarkColor,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (actionLabel != null && onActionTap != null)
                  TextButton(
                    onPressed: onActionTap,
                    child: Text(
                      actionLabel!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: contentTopGap),
          child,
        ],
      ),
    );
  }
}
