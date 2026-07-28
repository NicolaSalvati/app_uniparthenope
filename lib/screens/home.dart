import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/widget/ServicesWidget/CalendarWidget/calendar_card.dart';
import 'package:appuniparthenope/widget/alert_dialog.dart';
import 'package:appuniparthenope/widget/update_dialog.dart';
import 'package:appuniparthenope/provider/update_provider.dart';
import 'package:appuniparthenope/service/notification_service.dart';
import 'package:appuniparthenope/core/service_locator.dart';
import 'package:appuniparthenope/widget/redesign/r_navbar.dart';
import 'package:appuniparthenope/widget/redesign/r_nav_router.dart';
import 'package:appuniparthenope/theme/redesign_colors.dart';
import 'package:appuniparthenope/theme/redesign_text.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'dart:async';
import 'dart:io' show File;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_localizations.dart';
import '../provider/auth_provider.dart';
import '../provider/bottom_nav_bar_provider.dart';
import '../utilityFunctions/auth_utils_function.dart';
import '../utilityFunctions/student_utils_function.dart';
import '../widget/HomeWidget/section_title.dart';
import '../widget/HomeWidget/personal_home_widget.dart';
import '../widget/HomeWidget/service_user_group.dart';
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
    _setNavBarIndex();
  }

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

  Future<void> _requestNotificationPermissions() async {
    final notificationService = getIt<NotificationService>();
    try {
      await notificationService.requestPermissions();
    } catch (_) {
      return;
    }
  }

  void _setNavBarIndex() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bottomNavBarProvider =
          Provider.of<BottomNavBarProvider>(context, listen: false);
      bottomNavBarProvider.updateIndex(1);
    });
  }

  Future<void> _loadData() async {
    final authenticatedUser =
        Provider.of<AuthProvider>(context, listen: false).authenticatedUser;

    AppLogger.info('HOME LOAD start hasUser=${authenticatedUser != null}');

    if (authenticatedUser != null) {
      if (!mounted) return;

      if (authenticatedUser.user.grpDes == 'Studenti') {
        AppLogger.info(
          'HOME LOAD role=Studenti userId=${authenticatedUser.user.userId}',
        );
        await StudentUtils.anagrafeUser(context, authenticatedUser.user);
        if (!mounted) return;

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
        unawaited(
          StudentUtils.fetchDataAndUpdateStats(context, authenticatedUser.user)
              .catchError((e, stackTrace) {
            AppLogger.warning(
                'HOME LOAD career stats background failure', e, stackTrace);
          }),
        );
        AppLogger.info('HOME LOAD studenti data completed');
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
      return const Scaffold(body: ColoredBox(color: RColors.parchment));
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
        Navigator.pushReplacementNamed(context, '/profileStudent',
            arguments: updatedAnagrafeUser);
      }
    }

    final isStudent = authenticatedUser.user.grpDes == 'Studenti';

    if (!isStudent) {
      // Docenti / PTA: interfaccia non ancora coperta dal redesign.
      return Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 70),
              PersonalCardUser(
                onTap: profileTap,
                firstName: authenticatedUser.user.firstName ?? '',
                lastName: authenticatedUser.user.lastName ?? '',
                identificativoLabel:
                    '${AppLocalizations.of(context).translate('profid')}:',
                id: authenticatedUser.user.docenteId?.toString() ?? 'N/A',
                profileImage: profileImage,
              ),
              const SizedBox(height: 20),
              SectionTitle(
                  title: AppLocalizations.of(context).translate('calendar')),
              const CalendarCard(),
              const SizedBox(height: 20),
              SectionTitle(
                  title: AppLocalizations.of(context).translate('services')),
              ServiceGroupProfCard(authenticatedUser: authenticatedUser),
              const SizedBox(height: 10),
            ],
          ),
        ),
        bottomNavigationBar: const BottomNavBarProfComponent(),
      );
    }

    return _RStudentHome(
      firstName: authenticatedUser.user.firstName ?? '',
      lastName: authenticatedUser.user.lastName ?? '',
      profileImage: profileImage,
      cdsDes: selectedCareer?['cdsDes']?.toString() ?? '',
      matricola: selectedCareer?['matricola']?.toString() ?? '—',
      annoCorso:
          selectedCareer?['dettaglioTratto']?['annoCorso']?.toString(),
      onAvatarTap: profileTap,
    );
  }
}

class _RStudentHome extends StatelessWidget {
  final String firstName;
  final String lastName;
  final String? profileImage;
  final String cdsDes;
  final String matricola;
  final String? annoCorso;
  final VoidCallback onAvatarTap;

  const _RStudentHome({
    required this.firstName,
    required this.lastName,
    required this.profileImage,
    required this.cdsDes,
    required this.matricola,
    required this.annoCorso,
    required this.onAvatarTap,
  });

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buongiorno,';
    if (hour < 18) return 'Buon pomeriggio,';
    return 'Buonasera,';
  }

  String get _annoAccademico {
    final now = DateTime.now();
    final startYear = now.month >= 9 ? now.year : now.year - 1;
    final endYear = (startYear + 1) % 100;
    return '$startYear/${endYear.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final totalExamStats =
        context.watch<ExamDataProvider>().totalExamStudent;
    final allExams = context.watch<ExamDataProvider>().allExamStudent;
    final reservations =
        context.watch<ExamDataProvider>().allReservationInfo;

    final cfuPar = totalExamStats?.cfuPar.toInt() ??
        (allExams
                ?.where((e) => e.status.esito == 'S')
                .fold<double>(0, (s, e) => s + (e.cfu ?? 0))
                .toInt() ??
            0);
    final cfuTot = totalExamStats?.cfuTot.toInt() ??
        (allExams?.fold<double>(0, (s, e) => s + (e.cfu ?? 0)).toInt() ?? 0);
    final numAdSuperate = totalExamStats?.numAdSuperate ??
        allExams?.where((e) => e.status.esito == 'S').length ??
        0;
    final totAdSuperate = totalExamStats?.totAdSuperate ?? allExams?.length ?? 0;
    final progress = cfuTot > 0 ? (cfuPar / cfuTot).clamp(0, 1).toDouble() : 0.0;

    final nextReservation = _nextReservation(reservations);

    return Scaffold(
      backgroundColor: RColors.parchment,
      extendBody: true,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ---- home-hero ----
            _HomeHeroContent(
              greeting: _greeting,
              fullName: '$firstName $lastName'.trim(),
              cdsDes: cdsDes,
              profileImage: profileImage,
              onAvatarTap: onAvatarTap,
            ),

            // ---- id-card ----
            Transform.translate(
              offset: const Offset(0, -26),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                decoration: BoxDecoration(
                  color: RColors.card,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: RColors.shadow,
                ),
                child: Row(
                  children: [
                    Expanded(
                        child: _IdCell(label: 'Matricola', value: matricola)),
                    _IdDivider(),
                    Expanded(
                        child:
                            _IdCell(label: 'Anno Acc.', value: _annoAccademico)),
                    _IdDivider(),
                    Expanded(
                      child: _IdCell(
                        label: 'Anno',
                        value: annoCorso != null ? '$annoCorso°' : '—',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionHead(
                    title: 'Percorso accademico',
                    linkLabel: 'Libretto →',
                    onTap: () => Navigator.pushReplacementNamed(
                        context, '/carrerStudent'),
                  ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: RColors.card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: RColors.line),
                      boxShadow: RColors.shadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text('$cfuPar',
                                style: RText.fraunces(
                                    size: 30, weight: FontWeight.w600)),
                            const SizedBox(width: 3),
                            Text('/ $cfuTot CFU',
                                style: RText.sans(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: RColors.inkSoft)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('$numAdSuperate esami sostenuti su $totAdSuperate',
                            style: RText.sans(
                                size: 10.5,
                                weight: FontWeight.w600,
                                color: RColors.inkSoft)),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            backgroundColor: RColors.azzurroPale,
                            valueColor:
                                const AlwaysStoppedAnimation(RColors.gold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  _SectionHead(
                    title: 'Prossimo appello',
                    linkLabel: 'Tutti →',
                    onTap: () => Navigator.pushReplacementNamed(
                        context, '/listaAppelliStudent'),
                  ),
                  if (nextReservation == null)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: RColors.card,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: RColors.shadow,
                        border: const Border(
                            left: BorderSide(color: RColors.gold, width: 4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('NESSUN APPELLO PRENOTATO',
                              style: RText.sans(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: RColors.inkSoft,
                                  letterSpacing: 0.5)),
                          const SizedBox(height: 6),
                          Text('Non hai esami in programma',
                              style: RText.fraunces(size: 16)),
                          const SizedBox(height: 6),
                          Text(
                            'Prenota un appello dalla Bacheca Esami per vederlo comparire qui.',
                            style: RText.sans(
                                size: 12, color: RColors.inkSoft, height: 1.4),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: () => Navigator.pushReplacementNamed(
                                context, '/listaAppelliStudent'),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: RColors.azzurroDeep,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text('Vai alla bacheca →',
                                  style: RText.sans(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    _NextExamCard(reservation: nextReservation),
                ],
              ),
            ),
            const SizedBox(height: 96),
          ],
        ),
      ),
      bottomNavigationBar: RNavBar(
        current: RNavTab.home,
        onTap: (tab) => handleRNavTap(context, RNavTab.home, tab),
      ),
    );
  }

  ReservationInfo? _nextReservation(List<ReservationInfo>? reservations) {
    if (reservations == null || reservations.isEmpty) return null;
    final now = DateTime.now();
    final upcoming = reservations
        .map((r) => (r, r.getDateTimeFromString()))
        .where((e) => e.$2 != null && e.$2!.isAfter(now))
        .toList()
      ..sort((a, b) => a.$2!.compareTo(b.$2!));
    return upcoming.isEmpty ? null : upcoming.first.$1;
  }
}

class _HomeHeroContent extends StatelessWidget {
  final String greeting;
  final String fullName;
  final String cdsDes;
  final String? profileImage;
  final VoidCallback onAvatarTap;

  const _HomeHeroContent({
    required this.greeting,
    required this.fullName,
    required this.cdsDes,
    required this.profileImage,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = profileImage != null && profileImage!.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
      decoration: const BoxDecoration(gradient: RColors.heroGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(greeting, style: RText.eyebrow(color: RColors.goldSoft)),
                        const SizedBox(height: 4),
                        Text(fullName, style: RText.heroTitle()),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: onAvatarTap,
                    customBorder: const CircleBorder(),
                    child: Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: RColors.goldSoft, width: 2.5),
                      image: hasImage
                          ? DecorationImage(
                              image: FileImage(File(profileImage!)),
                              fit: BoxFit.cover,
                            )
                          : const DecorationImage(
                              image:
                                  AssetImage('assets/user_profile_default.jpg'),
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                  ),
                ],
              ),
              if (cdsDes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    cdsDes,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: RText.sans(
                        size: 10.5, weight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IdCell extends StatelessWidget {
  final String label;
  final String value;
  const _IdCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label.toUpperCase(),
            style: RText.sans(
                size: 9.5,
                weight: FontWeight.w700,
                color: RColors.inkSoft,
                letterSpacing: 0.5)),
        const SizedBox(height: 6),
        Text(value, style: RText.fraunces(size: 17, weight: FontWeight.w700)),
      ],
    );
  }
}

class _IdDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 34, color: RColors.line);
}

class _SectionHead extends StatelessWidget {
  final String title;
  final String linkLabel;
  final VoidCallback onTap;

  const _SectionHead(
      {required this.title, required this.linkLabel, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13, top: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: RText.sectionTitle()),
          InkWell(
            onTap: onTap,
            child: Text(linkLabel,
                style: RText.sans(
                    size: 11, weight: FontWeight.w700, color: RColors.gold)),
          ),
        ],
      ),
    );
  }
}

class _NextExamCard extends StatelessWidget {
  final ReservationInfo reservation;
  const _NextExamCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final date = reservation.getDateTimeFromString();
    final dateLabel = date != null
        ? '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'
        : '';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RColors.line),
        boxShadow: RColors.shadow,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: RColors.gold,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: date != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${date.day}',
                          style: RText.fraunces(
                              size: 16,
                              weight: FontWeight.w700,
                              color: Colors.white)),
                      Text(_monthShort(date.month),
                          style: RText.sans(
                              size: 8,
                              weight: FontWeight.w700,
                              color: Colors.white)),
                    ],
                  )
                : const Icon(Icons.event, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reservation.nomeAppello ?? '',
                    style: RText.fraunces(size: 14, weight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(
                  [
                    if (dateLabel.isNotEmpty) dateLabel,
                    if ((reservation.aulaDes ?? '').isNotEmpty)
                      reservation.aulaDes!,
                  ].join(' · '),
                  style: RText.sans(size: 10.5, color: RColors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _monthShort(int m) => const [
        'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU',
        'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC',
      ][m - 1];
}
