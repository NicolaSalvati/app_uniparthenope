import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/widget/ServicesWidget/CareerWidget/total_exam_student_card.dart';
import 'package:appuniparthenope/widget/ServicesWidget/CareerWidget/single_exam_card.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/navbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../provider/auth_provider.dart';
import '../../provider/bottom_nav_bar_provider.dart';
import '../../widget/custom_loading_indicator.dart';

class StudentCarrerPage extends StatefulWidget {
  const StudentCarrerPage({super.key});

  @override
  State<StudentCarrerPage> createState() => _StudentCarrerPageState();
}

class _StudentCarrerPageState extends State<StudentCarrerPage> {
  static const bool _useModernCareerExperience = true;
  static const double _careerListBottomSpacing = 20;

  @override
  void initState() {
    super.initState();
    // Aggiorna l'indice della bottom nav bar dopo il build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<BottomNavBarProvider>(context, listen: false)
            .updateIndex(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authenticatedUser =
        Provider.of<AuthProvider>(context, listen: false).authenticatedUser;
    final totalExamStats =
        Provider.of<ExamDataProvider>(context).totalExamStudent;
    final aritmeticAverageStats =
        Provider.of<ExamDataProvider>(context).aritmeticAverageStatsStudent;
    final weightedAverageStats =
        Provider.of<ExamDataProvider>(context).weightedAverageStatsStudent;
    final allExamInfo = Provider.of<ExamDataProvider>(context).allExamStudent;
    final averageLoadWarningKey =
        Provider.of<ExamDataProvider>(context).averageLoadWarningKey;
    final resolvedTotalExamStats =
        _resolveTotalExamStats(totalExamStats, allExamInfo);
    final resolvedWeightedAverageStats =
        _resolveAverageStats(weightedAverageStats);

    // Verifica lo stato della carriera
    CareerState careerState = checkCareerState(
      totalExamStats: totalExamStats,
      aritmeticAverageStats: aritmeticAverageStats,
      weightedAverageStats: weightedAverageStats,
      allExamInfo: allExamInfo,
    );

    // In base allo stato, mostra il contenuto corretto
    switch (careerState) {
      case CareerState.loading:
        return Scaffold(
          appBar:
              NavbarComponent(role: authenticatedUser!.user.grpDes.toString()),
          body: Center(
            child: CustomLoadingIndicator(
              text: AppLocalizations.of(context).translate('loading_career'),
              slowText:
                  AppLocalizations.of(context).translate('loading_career_slow'),
              myColor: AppColors.primaryColor,
            ),
          ),
          bottomNavigationBar: const BottomNavBarComponent(),
        );
      case CareerState.empty:
        return Scaffold(
          appBar: const NavbarComponent(),
          body: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              const SizedBox(height: 80),
              Center(
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 5,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.school,
                          size: 50,
                          color: Colors.orangeAccent,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          AppLocalizations.of(context).translate('empty_exam'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.detailsColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: const BottomNavBarComponent(),
        );
      case CareerState.populated:
        return Scaffold(
          appBar: const NavbarComponent(),
          body: _useModernCareerExperience
              ? _buildModernCareer(
                  context,
                  totalExamStats: resolvedTotalExamStats,
                  weightedAverageStats: resolvedWeightedAverageStats,
                  allExamInfo: allExamInfo!,
                  averageLoadWarningKey: averageLoadWarningKey,
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    if (averageLoadWarningKey != null)
                      _CareerWarningBanner(
                        message: AppLocalizations.of(context)
                            .translate(averageLoadWarningKey),
                      ),
                    const SizedBox(height: 10),
                    Center(
                      child: TotalExamStudentCard(
                        mediaTrentesimi:
                            _formatAverageTrenta(weightedAverageStats),
                        mediaCentesimi:
                            _formatAverageCentodieci(weightedAverageStats),
                        totTrentesimi:
                            _formatAverageBaseTrenta(weightedAverageStats),
                        totCentesimi:
                            _formatAverageBaseCentodieci(weightedAverageStats),
                        cfuPar: '${resolvedTotalExamStats.cfuPar.toInt()}',
                        cfuTot: '${resolvedTotalExamStats.cfuTot.toInt()}',
                        examSuperati: resolvedTotalExamStats.numAdSuperate,
                        examTotali: resolvedTotalExamStats.totAdSuperate,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          kBottomNavigationBarHeight +
                              MediaQuery.viewPaddingOf(context).bottom +
                              _careerListBottomSpacing,
                        ),
                        itemCount: allExamInfo!.length,
                        itemBuilder: (context, index) {
                          final singleExam = allExamInfo[index];
                          Color colorCard = singleExam.status.esito != "S"
                              ? const Color.fromARGB(255, 159, 158, 158)
                              : AppColors.primaryColor;
                          String voteExam = singleExam.status.esito != "S"
                              ? "??"
                              : singleExam.status.voto != null
                                  ? singleExam.status.voto!.toInt().toString()
                                  : "OK";
                          bool withHonors = singleExam.status.lode == 1;
                          return SingleExamCard(
                            key: UniqueKey(),
                            index: index + 1,
                            cfuExam: singleExam.cfu!.toInt().toString(),
                            titleExam: singleExam.nome.toString(),
                            dateExam: singleExam.status.data != ""
                                ? '- ${AppLocalizations.of(context).translate('completed')}: ${singleExam.status.data!.toString().split(" ")[0]}'
                                : "",
                            voteExam: voteExam,
                            colorCard: colorCard,
                            withHonors: withHonors,
                          );
                        },
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: const BottomNavBarComponent(),
        );
    }
  }

  Widget _buildModernCareer(
    BuildContext context, {
    required dynamic totalExamStats,
    required dynamic weightedAverageStats,
    required List<dynamic> allExamInfo,
    required String? averageLoadWarningKey,
  }) {
    return Column(
      children: [
        if (averageLoadWarningKey != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _CareerWarningBanner(
              message:
                  AppLocalizations.of(context).translate(averageLoadWarningKey),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
          child: TotalExamStudentCard(
            mediaTrentesimi: _formatAverageTrenta(weightedAverageStats),
            mediaCentesimi: _formatAverageCentodieci(weightedAverageStats),
            totTrentesimi: _formatAverageBaseTrenta(weightedAverageStats),
            totCentesimi: _formatAverageBaseCentodieci(weightedAverageStats),
            cfuPar: '${(totalExamStats.cfuPar as num).toInt()}',
            cfuTot: '${(totalExamStats.cfuTot as num).toInt()}',
            examSuperati: totalExamStats.numAdSuperate,
            examTotali: totalExamStats.totAdSuperate,
          ),
        ),
        Expanded(
          child: ListView.builder(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              kBottomNavigationBarHeight +
                  MediaQuery.viewPaddingOf(context).bottom +
                  _careerListBottomSpacing,
            ),
            itemCount: allExamInfo.length,
            itemBuilder: (context, index) {
              final singleExam = allExamInfo[index];
              final isPassed = singleExam.status.esito == "S";
              final withHonors = singleExam.status.lode == 1;
              final voteExam = !isPassed
                  ? "??"
                  : singleExam.status.voto != null
                      ? singleExam.status.voto!.toInt().toString()
                      : "OK";
              final completedDate = singleExam.status.data != ""
                  ? singleExam.status.data!.toString().split(" ")[0]
                  : null;

              return _ModernCareerExamCard(
                titleExam: singleExam.nome.toString(),
                cfuExam: singleExam.cfu!.toInt().toString(),
                voteExam: voteExam,
                isPassed: isPassed,
                withHonors: withHonors,
                completedDate: completedDate,
              );
            },
          ),
        ),
      ],
    );
  }

  dynamic _resolveTotalExamStats(
    dynamic totalExamStats,
    List<dynamic>? allExamInfo,
  ) {
    if (totalExamStats != null) return totalExamStats;

    final exams = allExamInfo ?? const [];
    final passedExams =
        exams.where((exam) => exam.status.esito == 'S').toList(growable: false);
    final completedCfu = passedExams.fold<double>(
      0,
      (sum, exam) => sum + ((exam.cfu as num?)?.toDouble() ?? 0),
    );
    final totalCfu = exams.fold<double>(
      0,
      (sum, exam) => sum + ((exam.cfu as num?)?.toDouble() ?? 0),
    );

    return _CareerSummaryData(
      totAdSuperate: exams.length,
      numAdSuperate: passedExams.length,
      cfuPar: completedCfu,
      cfuTot: totalCfu,
    );
  }

  dynamic _resolveAverageStats(dynamic weightedAverageStats) {
    return weightedAverageStats;
  }

  String _formatAverageTrenta(dynamic weightedAverageStats) {
    if (weightedAverageStats == null) return '--';
    return (weightedAverageStats.trenta as num).toStringAsFixed(1);
  }

  String _formatAverageCentodieci(dynamic weightedAverageStats) {
    if (weightedAverageStats == null) return '--';
    return (weightedAverageStats.centodieci as num).toStringAsFixed(1);
  }

  String _formatAverageBaseTrenta(dynamic weightedAverageStats) {
    if (weightedAverageStats == null) return '30';
    return weightedAverageStats.baseTrenta.toString();
  }

  String _formatAverageBaseCentodieci(dynamic weightedAverageStats) {
    if (weightedAverageStats == null) return '110';
    return weightedAverageStats.baseCentodieci.toString();
  }
}

enum CareerState { loading, empty, populated }

CareerState checkCareerState({
  required dynamic totalExamStats,
  required dynamic aritmeticAverageStats,
  required dynamic weightedAverageStats,
  required dynamic allExamInfo,
}) {
  if (allExamInfo == null) {
    return CareerState.loading;
  }

  if (allExamInfo.isEmpty) {
    return CareerState.empty;
  }

  return CareerState.populated;
}

class _CareerSummaryData {
  final int totAdSuperate;
  final int numAdSuperate;
  final double cfuPar;
  final double cfuTot;

  const _CareerSummaryData({
    required this.totAdSuperate,
    required this.numAdSuperate,
    required this.cfuPar,
    required this.cfuTot,
  });
}

class _CareerWarningBanner extends StatelessWidget {
  final String message;

  const _CareerWarningBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3C46D)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            color: Color(0xFF9A6700),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF7A5100),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernCareerExamCard extends StatelessWidget {
  final String titleExam;
  final String cfuExam;
  final String voteExam;
  final bool isPassed;
  final bool withHonors;
  final String? completedDate;

  const _ModernCareerExamCard({
    required this.titleExam,
    required this.cfuExam,
    required this.voteExam,
    required this.isPassed,
    required this.withHonors,
    required this.completedDate,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = isPassed ? AppColors.primaryColor : AppColors.lightGray;
    final accentColor = !isPassed
        ? AppColors.lightGray
        : withHonors
            ? AppColors.successColor
            : AppColors.detailsColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: statusColor.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDarkColor.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Text(
                      withHonors ? '30L' : voteExam,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleExam.split(' CFU').first,
                        style: const TextStyle(
                          color: AppColors.primaryDarkColor,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _CareerMetaChip(
                            icon: Icons.workspace_premium_outlined,
                            text: '$cfuExam CFU',
                          ),
                          _CareerMetaChip(
                            icon: isPassed
                                ? Icons.check_circle_outline_rounded
                                : Icons.hourglass_bottom_rounded,
                            text: !isPassed
                                ? AppLocalizations.of(context)
                                    .translate('exam_pending_state')
                                : withHonors
                                    ? AppLocalizations.of(context)
                                        .translate('exam_honors_state')
                                    : AppLocalizations.of(context)
                                        .translate('exam_passed_state'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (completedDate != null && completedDate!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: (isPassed
                          ? AppColors.successColor
                          : AppColors.primaryColor)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${AppLocalizations.of(context).translate('completed')}: $completedDate',
                  style: TextStyle(
                    color: isPassed
                        ? AppColors.successColor
                        : AppColors.primaryDarkColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CareerMetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _CareerMetaChip({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primaryColor, size: 15),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.primaryDarkColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
