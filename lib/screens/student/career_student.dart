import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../model/studentService/exam_data.dart';
import '../../provider/auth_provider.dart';
import '../../theme/redesign_colors.dart';
import '../../theme/redesign_text.dart';
import '../../widget/custom_loading_indicator.dart';
import '../../widget/redesign/hero_header.dart';
import '../../widget/redesign/r_nav_router.dart';
import '../../widget/redesign/r_navbar.dart';

class StudentCarrerPage extends StatefulWidget {
  const StudentCarrerPage({super.key});

  @override
  State<StudentCarrerPage> createState() => _StudentCarrerPageState();
}

class _StudentCarrerPageState extends State<StudentCarrerPage> {
  int _selectedYear = 1;

  @override
  Widget build(BuildContext context) {
    final selectedCareer =
        Provider.of<AuthProvider>(context, listen: false).selectedCareer;
    final totalExamStats =
        Provider.of<ExamDataProvider>(context).totalExamStudent;
    final weightedAverageStats =
        Provider.of<ExamDataProvider>(context).weightedAverageStatsStudent;
    final allExamInfo = Provider.of<ExamDataProvider>(context).allExamStudent;

    CareerState careerState = checkCareerState(allExamInfo: allExamInfo);

    return Scaffold(
      backgroundColor: RColors.parchment,
      extendBody: true,
      body: switch (careerState) {
        CareerState.loading => const Center(
            child: CustomLoadingIndicator(
              text: 'Caricamento libretto…',
              myColor: RColors.azzurroDeep,
            ),
          ),
        CareerState.empty => _buildEmpty(context, selectedCareer),
        CareerState.populated => _buildLibretto(
            context,
            cdsDes: selectedCareer?['cdsDes']?.toString() ?? '',
            totalExamStats: _resolveTotalExamStats(totalExamStats, allExamInfo),
            weightedAverageStats: weightedAverageStats,
            allExamInfo: allExamInfo!,
          ),
      },
      bottomNavigationBar: RNavBar(
        current: RNavTab.libretto,
        onTap: (tab) => handleRNavTap(context, RNavTab.libretto, tab),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, Map<String, dynamic>? career) {
    return RHeroHeader(
      eyebrow: (career?['cdsDes'] ?? '').toString(),
      title: 'Libretto',
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            const Icon(Icons.school_outlined, color: Colors.white, size: 40),
            const SizedBox(height: 14),
            Text('Nessun esame nel libretto',
                style: RText.sans(
                    size: 13, weight: FontWeight.w600, color: Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _buildLibretto(
    BuildContext context, {
    required String cdsDes,
    required _CareerSummaryData totalExamStats,
    required dynamic weightedAverageStats,
    required List<ExamData> allExamInfo,
  }) {
    final years = allExamInfo.map((e) => e.annoId ?? 1).toSet().toList()
      ..sort();
    if (years.isEmpty) years.add(1);
    if (!years.contains(_selectedYear)) _selectedYear = years.first;

    final examsForYear =
        allExamInfo.where((e) => (e.annoId ?? 1) == _selectedYear).toList()
          ..sort((a, b) {
            final da = _parseExamDate(a.status.data);
            final db = _parseExamDate(b.status.data);
            if (da == null && db == null) return 0;
            if (da == null) return 1;
            if (db == null) return -1;
            return da.compareTo(db);
          });

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RHeroHeader(eyebrow: cdsDes, title: 'Libretto'),
          Transform.translate(
            offset: const Offset(0, -20),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              decoration: BoxDecoration(
                color: RColors.card,
                borderRadius: BorderRadius.circular(20),
                boxShadow: RColors.shadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: RColors.goldPale,
                      border: Border.all(color: RColors.gold, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                  text: '${totalExamStats.cfuPar.toInt()}',
                                  style: RText.fraunces(
                                      size: 18, weight: FontWeight.w700)),
                              TextSpan(
                                  text: '/${totalExamStats.cfuTot.toInt()}',
                                  style: RText.sans(
                                      size: 11, color: RColors.inkSoft)),
                            ],
                          ),
                        ),
                        Text('CFU',
                            style: RText.sans(
                                size: 7,
                                weight: FontWeight.w700,
                                color: RColors.gold,
                                letterSpacing: 0.6)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      children: [
                        _FactRow(
                          label: 'Media aritmetica',
                          value: _formatAverageTrenta(weightedAverageStats),
                          suffix: '/30',
                        ),
                        _FactRow(
                          label: 'Media ponderata',
                          value: _formatAverageTrenta(weightedAverageStats),
                          suffix: '/30',
                        ),
                        _FactRow(
                          label: 'Esami sostenuti',
                          value: '${totalExamStats.numAdSuperate}',
                          suffix: '/${totalExamStats.totAdSuperate}',
                          last: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    for (final y in years)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _YearTab(
                          label: '$y° anno',
                          active: y == _selectedYear,
                          onTap: () => setState(() => _selectedYear = y),
                        ),
                      ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    color: RColors.card,
                    border: Border.all(color: RColors.line),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    boxShadow: RColors.shadow,
                  ),
                  child: examsForYear.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Nessun esame per questo anno.',
                            textAlign: TextAlign.center,
                            style:
                                RText.sans(size: 12, color: RColors.inkSoft),
                          ),
                        )
                      : Column(
                          children: [
                            for (int i = 0; i < examsForYear.length; i++)
                              _ExamRow(
                                exam: examsForYear[i],
                                isLast: i == examsForYear.length - 1,
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  _CareerSummaryData _resolveTotalExamStats(
    dynamic totalExamStats,
    List<ExamData>? allExamInfo,
  ) {
    if (totalExamStats != null) {
      return _CareerSummaryData(
        totAdSuperate: totalExamStats.totAdSuperate,
        numAdSuperate: totalExamStats.numAdSuperate,
        cfuPar: totalExamStats.cfuPar,
        cfuTot: totalExamStats.cfuTot,
      );
    }

    final exams = allExamInfo ?? const <ExamData>[];
    final passedExams =
        exams.where((exam) => exam.status.esito == 'S').toList(growable: false);
    final completedCfu = passedExams.fold<double>(
      0,
      (sum, exam) => sum + (exam.cfu ?? 0),
    );
    final totalCfu = exams.fold<double>(0, (sum, exam) => sum + (exam.cfu ?? 0));

    return _CareerSummaryData(
      totAdSuperate: exams.length,
      numAdSuperate: passedExams.length,
      cfuPar: completedCfu,
      cfuTot: totalCfu,
    );
  }

  String _formatAverageTrenta(dynamic weightedAverageStats) {
    if (weightedAverageStats == null) return '—';
    return (weightedAverageStats.trenta as num).toStringAsFixed(2);
  }
}

enum CareerState { loading, empty, populated }

CareerState checkCareerState({required List<ExamData>? allExamInfo}) {
  if (allExamInfo == null) return CareerState.loading;
  if (allExamInfo.isEmpty) return CareerState.empty;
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

class _FactRow extends StatelessWidget {
  final String label;
  final String value;
  final String suffix;
  final bool last;

  const _FactRow({
    required this.label,
    required this.value,
    required this.suffix,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: RColors.line)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: RText.sans(
                  size: 10.5, weight: FontWeight.w600, color: RColors.inkSoft)),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                    text: value,
                    style: RText.fraunces(size: 14.5, weight: FontWeight.w700)),
                TextSpan(
                    text: suffix,
                    style:
                        RText.sans(size: 9.5, color: RColors.inkSoft)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YearTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _YearTab(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 13),
        decoration: BoxDecoration(
          color: active ? RColors.card : RColors.goldPale,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          border: active
              ? const Border(
                  left: BorderSide(color: RColors.line),
                  top: BorderSide(color: RColors.line),
                  right: BorderSide(color: RColors.line),
                )
              : null,
        ),
        child: Text(label,
            style: RText.sans(
                size: 12.5,
                weight: FontWeight.w700,
                color: active ? RColors.ink : RColors.inkSoft)),
      ),
    );
  }
}

enum _ExamKind { pass, lode, ok, corso }

class _ExamRow extends StatelessWidget {
  final ExamData exam;
  final bool isLast;

  const _ExamRow({required this.exam, required this.isLast});

  _ExamKind get _kind {
    if (exam.status.esito != 'S') return _ExamKind.corso;
    if (exam.status.lode == 1) return _ExamKind.lode;
    if (exam.status.voto == null) return _ExamKind.ok;
    return _ExamKind.pass;
  }

  Color get _accent {
    switch (_kind) {
      case _ExamKind.pass:
        return RColors.sage;
      case _ExamKind.lode:
        return const Color(0xFF2E5F45);
      case _ExamKind.ok:
        return RColors.azzurro;
      case _ExamKind.corso:
        return RColors.gold;
    }
  }

  /// Colore di partenza della sfumatura di riga, fedele al mockup
  /// (`.exam-row.pass/.lode/.ok/.corso`).
  Color get _softBg {
    switch (_kind) {
      case _ExamKind.pass:
        return RColors.sageSoft;
      case _ExamKind.lode:
        return const Color(0xFFCFE3D6);
      case _ExamKind.ok:
        return RColors.azzurroPale;
      case _ExamKind.corso:
        return const Color(0xFFF3E4C4);
    }
  }

  String get _badge {
    switch (_kind) {
      case _ExamKind.pass:
        return exam.status.voto?.toInt().toString() ?? '—';
      case _ExamKind.lode:
        return '30L';
      case _ExamKind.ok:
        return 'OK';
      case _ExamKind.corso:
        return '—';
    }
  }

  String get _statusLabel {
    switch (_kind) {
      case _ExamKind.pass:
        return 'Superato';
      case _ExamKind.lode:
        return 'Con lode';
      case _ExamKind.ok:
        return 'Superato';
      case _ExamKind.corso:
        return 'In corso';
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = _parseExamDate(exam.status.data);
    final dateLabel = date != null ? _formatItalianDate(date) : null;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_softBg, RColors.card],
          stops: const [0, 0.6],
        ),
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: RColors.line)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: _accent),
          const SizedBox(width: 10),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _kind == _ExamKind.corso ? Colors.white : _accent,
              borderRadius: BorderRadius.circular(10),
              border: _kind == _ExamKind.corso
                  ? Border.all(color: RColors.gold, width: 1.5)
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(_badge,
                style: RText.fraunces(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: _kind == _ExamKind.corso ? RColors.gold : Colors.white,
                )),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exam.nome ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          RText.fraunces(size: 13, weight: FontWeight.w700)),
                  Text.rich(
                    TextSpan(
                      style: RText.sans(size: 10.5, color: RColors.inkSoft),
                      children: [
                        if (dateLabel != null) TextSpan(text: '$dateLabel · '),
                        TextSpan(
                          text: _statusLabel,
                          style: RText.sans(
                              size: 10.5, weight: FontWeight.w700, color: _accent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Text('${exam.cfu?.toInt() ?? 0} CFU',
                style: RText.sans(
                    size: 10.5, weight: FontWeight.w700, color: RColors.inkSoft)),
          ),
          ],
        ),
      ),
    );
  }
}

DateTime? _parseExamDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final token = raw.trim().split(' ').first;

  // Il server ha usato nel tempo formati diversi per questo campo
  // (ISO, o italiano con '/'): si prova ciascuno, altrimenti l'esame
  // finisce senza data invece di rompere l'ordinamento dell'intera
  // lista.
  final iso = DateTime.tryParse(token);
  if (iso != null) return iso;

  try {
    return DateFormat('dd/MM/yyyy').parseStrict(token);
  } catch (_) {
    return null;
  }
}

String _formatItalianDate(DateTime date) {
  const months = [
    'gen', 'feb', 'mar', 'apr', 'mag', 'giu',
    'lug', 'ago', 'set', 'ott', 'nov', 'dic',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
