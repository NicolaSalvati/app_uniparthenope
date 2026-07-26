import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import '../../theme/redesign_colors.dart';
import '../../theme/redesign_text.dart';
import '../../utilityFunctions/student_utils_function.dart';
import '../../widget/custom_loading_indicator.dart';
import '../../widget/redesign/hero_header.dart';
import '../../widget/redesign/r_nav_router.dart';
import '../../widget/redesign/r_navbar.dart';

class CourseStudentPage extends StatefulWidget {
  const CourseStudentPage({super.key});

  @override
  State<CourseStudentPage> createState() => _CourseStudentState();
}

class _CourseStudentState extends State<CourseStudentPage> {
  int _selectedIndex = 0;
  bool _isLoadingStatus = false;
  bool _statusLoadCompleted = false;
  bool _coursesRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _ensureCoursesLoaded();
      _loadCourseStatus();
    });
  }

  /// Il piano di studi non viene più precaricato altrove (era la vecchia
  /// griglia servizi della Home, rimossa nel redesign): se manca, lo
  /// richiede questa stessa pagina.
  Future<void> _ensureCoursesLoaded() async {
    if (_coursesRequested) return;
    final examProvider = Provider.of<ExamDataProvider>(context, listen: false);
    if (examProvider.allCourseStudent != null) return;

    _coursesRequested = true;
    final authenticatedUser =
        Provider.of<AuthProvider>(context, listen: false).authenticatedUser;
    if (authenticatedUser == null) return;
    await StudentUtils.allCourseStudent(context, authenticatedUser.user);
  }

  Future<void> _loadCourseStatus() async {
    if (_isLoadingStatus) return;

    setState(() {
      _isLoadingStatus = true;
      _statusLoadCompleted = false;
    });

    try {
      final authenticatedUser =
          Provider.of<AuthProvider>(context, listen: false).authenticatedUser;
      final allCourseInfo =
          Provider.of<ExamDataProvider>(context, listen: false)
              .allCourseStudent;

      if (authenticatedUser != null &&
          allCourseInfo != null &&
          allCourseInfo.isNotEmpty) {
        await StudentUtils.allStatusCourse(
          context,
          authenticatedUser.user,
          allCourseInfo,
        );
      }
    } catch (_) {
      return;
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStatus = false;
          _statusLoadCompleted = true;
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final examProvider = Provider.of<ExamDataProvider>(context);
    final allCourseInfo = examProvider.allCourseStudent;
    final allStatusCoursesMap = examProvider.statusCoursesMap;

    if (!_isLoadingStatus &&
        allCourseInfo != null &&
        allCourseInfo.isNotEmpty &&
        allStatusCoursesMap == null &&
        !_statusLoadCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadCourseStatus();
        }
      });
    }
  }

  double _calculateYearCfu(List<CourseInfo> courses) {
    return courses.fold<double>(0, (total, course) => total + course.cfu);
  }

  @override
  Widget build(BuildContext context) {
    final allCourseInfo =
        Provider.of<ExamDataProvider>(context).allCourseStudent;
    final courseLoadError =
        Provider.of<ExamDataProvider>(context).courseLoadError;
    final allStatusCoursesMap =
        Provider.of<ExamDataProvider>(context).statusCoursesMap;
    final pianoId = Provider.of<ExamDataProvider>(context).pianoId;

    final selectedCareer =
        Provider.of<AuthProvider>(context, listen: false).selectedCareer;

    if (selectedCareer == null) {
      return Scaffold(
        backgroundColor: RColors.parchment,
        body: Center(
          child: Text(
              AppLocalizations.of(context).translate('not_selected_career')),
        ),
        bottomNavigationBar: RNavBar(
          current: null,
          onTap: (tab) => handleRNavTap(context, null, tab),
        ),
      );
    }

    final durataAnni =
        selectedCareer['dettaglioTratto']['durataAnni'] as int? ?? 3;

    if (pianoId == null) {
      return Scaffold(
        backgroundColor: RColors.parchment,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.menu_book_outlined,
                      size: 44, color: RColors.gold),
                  const SizedBox(height: 14),
                  Text(
                    AppLocalizations.of(context)
                        .translate('error_loading_courses'),
                    textAlign: TextAlign.center,
                    style: RText.fraunces(size: 15, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: RNavBar(
          current: null,
          onTap: (tab) => handleRNavTap(context, null, tab),
        ),
      );
    }

    final coursesByYear = <int, List<CourseInfo>>{
      for (var y = 1; y <= durataAnni; y++) y: <CourseInfo>[],
    };
    if (allCourseInfo != null) {
      for (var course in allCourseInfo) {
        final year = course.annoId > durataAnni ? durataAnni : course.annoId;
        coursesByYear.putIfAbsent(year, () => []).add(course);
      }
    }

    final years = coursesByYear.keys.toList()..sort();
    if (!years.contains(_selectedIndex + 1) && years.isNotEmpty) {
      _selectedIndex = years.first - 1;
    }
    final selectedYear = _selectedIndex + 1;
    final selectedCourses = coursesByYear[selectedYear] ?? const [];
    final totalSelectedYearCfu = _calculateYearCfu(selectedCourses);

    Widget courseContent;
    if (allCourseInfo != null && !_isLoadingStatus && _statusLoadCompleted) {
      courseContent = selectedCourses.isEmpty
          ? _EmptyYear(year: selectedYear)
          : Column(
              children: [
                for (final course in selectedCourses)
                  _CourseRow(
                    course: course,
                    status: allStatusCoursesMap?[_courseStatusKey(course)]
                        ?.stato,
                  ),
              ],
            );
    } else if ((courseLoadError ?? '')
        .toLowerCase()
        .contains('payload corsi inconsistente')) {
      courseContent = Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: RColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: RColors.line),
        ),
        child: Text(
          'Lista corsi non valida ricevuta dal server. Riprova più tardi.',
          textAlign: TextAlign.center,
          style: RText.sans(
              size: 12.5, weight: FontWeight.w700, color: RColors.coral),
        ),
      );
    } else {
      courseContent = const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(
          child: CustomLoadingIndicator(
            text: 'Caricamento corsi…',
            myColor: RColors.azzurroDeep,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: RColors.parchment,
      extendBody: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RHeroHeader(
              eyebrow: 'Percorso di studi',
              title: 'Piano di studi',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Transform.translate(
              offset: const Offset(0, -20),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: RColors.card,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: RColors.shadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: RColors.azzurroPale,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.menu_book_rounded,
                          color: RColors.azzurroDeep, size: 19),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$selectedYear° anno accademico',
                              style: RText.fraunces(
                                  size: 15, weight: FontWeight.w600)),
                          Text(
                            (selectedCareer['cdsDes'] ?? '').toString(),
                            style: RText.sans(
                                size: 10.5,
                                weight: FontWeight.w600,
                                color: RColors.inkSoft),
                          ),
                        ],
                      ),
                    ),
                    _CorsiStat(n: '${selectedCourses.length}', l: 'Corsi'),
                    const SizedBox(width: 14),
                    _CorsiStat(
                        n: totalSelectedYearCfu % 1 == 0
                            ? totalSelectedYearCfu.toInt().toString()
                            : totalSelectedYearCfu.toStringAsFixed(1),
                        l: 'CFU'),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      for (final y in years)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _YearChip(
                            label: '$y°',
                            active: y == selectedYear,
                            onTap: () =>
                                setState(() => _selectedIndex = y - 1),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  courseContent,
                  SizedBox(height: MediaQuery.paddingOf(context).bottom + 90),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RNavBar(
        current: null,
        onTap: (tab) => handleRNavTap(context, null, tab),
      ),
    );
  }
}

String _courseStatusKey(CourseInfo course) {
  final codice = course.codice.trim();
  if (codice.isNotEmpty) return codice;
  return 'ad:${course.adId}';
}

class _CorsiStat extends StatelessWidget {
  final String n;
  final String l;
  const _CorsiStat({required this.n, required this.l});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(n,
            style: RText.fraunces(
                size: 16, weight: FontWeight.w700, color: RColors.azzurroDeep)),
        Text(l.toUpperCase(),
            style: RText.sans(
                size: 8,
                weight: FontWeight.w700,
                color: RColors.inkSoft,
                letterSpacing: 0.5)),
      ],
    );
  }
}

class _YearChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _YearChip(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
        decoration: BoxDecoration(
          color: active ? RColors.azzurroDeep : RColors.card,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
              color: active ? RColors.azzurroDeep : RColors.line),
        ),
        child: Text(label,
            style: RText.sans(
                size: 12.5,
                weight: FontWeight.w700,
                color: active ? Colors.white : RColors.inkSoft)),
      ),
    );
  }
}

class _EmptyYear extends StatelessWidget {
  final int year;
  const _EmptyYear({required this.year});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RColors.line),
      ),
      child: Column(
        children: [
          const Icon(Icons.school_outlined, size: 34, color: RColors.inkSoft),
          const SizedBox(height: 12),
          Text('Nessun corso per il $year° anno.',
              textAlign: TextAlign.center,
              style: RText.sans(size: 12.5, color: RColors.inkSoft)),
        ],
      ),
    );
  }
}

class _CourseRow extends StatelessWidget {
  final CourseInfo course;
  final String? status;

  const _CourseRow({required this.course, required this.status});

  bool get _isPassed =>
      (status ?? '').toLowerCase().contains('super');

  @override
  Widget build(BuildContext context) {
    final accent = _isPassed ? RColors.sage : RColors.gold;
    final bg = _isPassed ? RColors.sageSoft : RColors.goldPale;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RColors.line),
        gradient: LinearGradient(
          colors: [bg, RColors.card],
          stops: const [0, 0.65],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${course.cfu.toInt()}',
                    style: RText.fraunces(
                        size: 15, weight: FontWeight.w700, color: Colors.white)),
                Text('CFU',
                    style: RText.sans(
                        size: 7,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.4)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(course.nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: RText.fraunces(size: 13.5, weight: FontWeight.w600)),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text('# ${course.codice}',
                        style: RText.sans(size: 10, color: RColors.inkSoft)),
                    const SizedBox(width: 10),
                    Text(
                      status ??
                          AppLocalizations.of(context)
                              .translate('state_not_available'),
                      style: RText.sans(
                          size: 10, weight: FontWeight.w700, color: accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
