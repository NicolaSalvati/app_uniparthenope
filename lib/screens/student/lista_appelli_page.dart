import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../main.dart';
import '../../model/studentService/check_appello_data.dart';
import '../../model/studentService/reservation_data.dart';
import '../../provider/check_exam_provider.dart';
import '../../provider/exam_provider.dart';
import '../../theme/redesign_colors.dart';
import '../../theme/redesign_text.dart';
import '../../utilityFunctions/exam_utils_function.dart';
import '../../utilityFunctions/student_utils_function.dart';
import '../../widget/custom_loading_indicator.dart';
import '../../widget/compact_loading_dialog.dart';
import '../../widget/redesign/hero_header.dart';
import '../../widget/redesign/r_nav_router.dart';
import '../../widget/redesign/r_navbar.dart';

/// 📋 Schermata Semplificata per Visualizzare gli Appelli Disponibili
///
/// Questa schermata mostra:
/// - Lista di appelli disponibili per lo studente
/// - Possibilità di prenotarsi a un appello
/// - Loading states e error handling
/// - Pull-to-refresh per aggiornare la lista
class ListaAppelliPage extends StatefulWidget {
  const ListaAppelliPage({super.key});

  @override
  State<ListaAppelliPage> createState() => _ListaAppelliPageState();
}

class _ListaAppelliPageState extends State<ListaAppelliPage> {
  late CheckDateExamProvider checkExamProvider;
  bool _isInitialized = false;

  // ---- Bacheca Esami (redesign): stato della UI unificata ----
  int _selectedSegment = 1; // 0 Prenotati, 1 Disponibili, 2 Scaduti
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Carica gli appelli al primo avvio
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAppelli();
    });
  }

  /// Carica gli appelli dall'API
  ///
  /// Recupera dati da AuthProvider e ExamProvider, quindi chiama il provider
  Future<void> _loadAppelli({bool forceRefresh = false}) async {
    if (_isInitialized) return;

    checkExamProvider =
        Provider.of<CheckDateExamProvider>(context, listen: false);

    final examSessionContext =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (!mounted) return;

    if (examSessionContext == null) {
      _showErrorSnapBar(
          AppLocalizations.of(context).translate('user_data_unavailable'));
      return;
    }

    await _loadAppelliWithCourseList(
      examSessionContext.user,
      examSessionContext.password,
      examSessionContext.cdsId,
      examSessionContext.courseList,
      forceRefresh: forceRefresh,
    );
  }

  /// Carica gli appelli con lista corsi disponibile
  Future<void> _loadAppelliWithCourseList(
    dynamic user,
    String password,
    int cdsId,
    dynamic courseList, {
    bool forceRefresh = false,
  }) async {
    try {
      await checkExamProvider.fetchAllAppelliStudent(
        userId: user.userId!,
        password: password,
        cdsId: cdsId,
        courseList: courseList,
        forceRefresh: forceRefresh,
      );

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnapBar(
          '${AppLocalizations.of(context).translate('error_loading_exam_sessions')}: $e');
    }
  }

  /// Gestisce la prenotazione a un appello
  Future<void> _handlePrenotazione(CheckAppello appello) async {
    final examSessionContext =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (!mounted) return;

    if (examSessionContext == null) {
      _showErrorDialog(
        AppLocalizations.of(context).translate('error'),
        AppLocalizations.of(context).translate('user_data_unavailable'),
      );
      return;
    }

    if (appello.adId == null || appello.appId == null) {
      _showErrorDialog(
        AppLocalizations.of(context).translate('error'),
        AppLocalizations.of(context).translate('invalid_exam_data'),
      );
      return;
    }

    // Mostra dialog di conferma
    final conferma = await _showConfirmDialog(appello);
    if (conferma != true) return;

    // Mostra loading
    if (mounted) {
      showCompactLoadingDialog(
        context,
        message: AppLocalizations.of(context).translate('booking_exam_loading'),
        slowMessage:
            AppLocalizations.of(context).translate('booking_exam_loading_slow'),
      );
    }

    try {
      // Esegui la prenotazione
      final result = await checkExamProvider.bookExamAppello(
        userId: examSessionContext.user.userId!,
        password: examSessionContext.password,
        cdsId: examSessionContext.cdsId,
        adId: appello.adId!,
        appId: appello.appId!,
        dettaglioTratto: examSessionContext.dettaglioTratto,
        courseList: examSessionContext.courseList,
      );

      if (!mounted) return;

      if (result.isSuccess) {
        // Ricarica le prenotazioni
        await StudentUtils.allReservationStudent(
            context, examSessionContext.user);
        if (!mounted) return;

        // Chiudi il loading solo dopo il refresh, per non mostrare la lista
        // mentre si aggiorna sotto al dialog.
        Navigator.of(context).pop();

        _showSuccessDialog(
          AppLocalizations.of(context).translate('success'),
          AppLocalizations.of(context).translate('booking_exam_success'),
        );
      } else {
        Navigator.of(context).pop();
        _showErrorDialog(
          AppLocalizations.of(context).translate('error'),
          result.errorMessage ??
              AppLocalizations.of(context).translate('booking_exam_error'),
        );
      }
    } catch (e) {
      if (!mounted) return;
      // Chiudi dialog loading
      Navigator.of(context).pop();
      _showErrorDialog(
        AppLocalizations.of(context).translate('error'),
        '${AppLocalizations.of(context).translate('unexpected_error')}: $e',
      );
    }
  }

  /// Mostra dialog di conferma prenotazione
  Future<bool?> _showConfirmDialog(CheckAppello appello) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDarkColor.withValues(alpha: 0.18),
                blurRadius: 30,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.blueGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context)
                            .translate('booking_exam_confirm_title'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (appello.esame != null)
                _ExamDetailChip(
                    icon: Icons.menu_book_rounded, text: appello.esame!),
              if (appello.dataEsame != null) ...[
                const SizedBox(height: 8),
                _ExamDetailChip(
                    icon: Icons.calendar_today_outlined,
                    text: appello.dataEsame!),
              ],
              if (appello.docenteCompleto != null) ...[
                const SizedBox(height: 8),
                _ExamDetailChip(
                    icon: Icons.person_outline_rounded,
                    text: appello.docenteCompleto!),
              ],
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)
                    .translate('booking_exam_confirm_message'),
                style: const TextStyle(
                  color: AppColors.primaryDarkColor,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDarkColor,
                        side: BorderSide(
                          color: AppColors.primaryColor.withValues(alpha: 0.18),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        AppLocalizations.of(context).translate('cancel'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                      ),
                      label: Text(
                        AppLocalizations.of(context).translate('confirm'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Mostra dialog di successo
  void _showSuccessDialog(String title, String message) {
    _showFeedbackDialog(
      title: title,
      message: message,
      accentColor: AppColors.successColor,
      icon: Icons.check_circle_rounded,
    );
  }

  /// Mostra dialog di errore
  void _showErrorDialog(String title, String message) {
    _showFeedbackDialog(
      title: title,
      message: message,
      accentColor: AppColors.errorColor,
      icon: Icons.error_outline_rounded,
      scrollable: true,
    );
  }

  void _showFeedbackDialog({
    required String title,
    required String message,
    required Color accentColor,
    required IconData icon,
    bool scrollable = false,
  }) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDarkColor.withValues(alpha: 0.12),
                blurRadius: 30,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              scrollable
                  ? _ScrollableDialogMessage(message)
                  : Text(
                      message,
                      style: const TextStyle(
                        color: AppColors.primaryDarkColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                  ),
                  child: Text(AppLocalizations.of(context).translate('ok')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Mostra SnackBar di errore
  void _showErrorSnapBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.errorColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkExamProvider = Provider.of<CheckDateExamProvider>(context);
    final groupedAppelli = checkExamProvider.groupedAppelliByExam;
    final isLoading = checkExamProvider.isLoading;
    final errorMessage = checkExamProvider.errorMessage;

    final reservations =
        Provider.of<ExamDataProvider>(context).allReservationInfo ??
            const <ReservationInfo>[];
    final now = DateTime.now();

    final upcomingReservations = reservations.where((r) {
      final date = r.getDateTimeFromString();
      return date == null || !date.isBefore(DateTime(now.year, now.month, now.day));
    }).toList()
      ..sort((a, b) {
        final da = a.getDateTimeFromString();
        final db = b.getDateTimeFromString();
        if (da == null || db == null) return 0;
        return da.compareTo(db);
      });
    final expiredReservations = reservations.where((r) {
      final date = r.getDateTimeFromString();
      return date != null && date.isBefore(DateTime(now.year, now.month, now.day));
    }).toList();

    final query = _searchQuery.trim().toLowerCase();
    final filteredGrouped = query.isEmpty
        ? groupedAppelli
        : Map<String, List<CheckAppello>>.fromEntries(
            groupedAppelli.entries.where(
              (e) => e.key.toLowerCase().contains(query),
            ),
          );

    return Scaffold(
      backgroundColor: RColors.parchment,
      extendBody: true,
      body: RefreshIndicator(
        onRefresh: () => _loadAppelliForced(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RHeroHeader(
                eyebrow: 'Area studente',
                title: 'Bacheca Esami',
                bottomSpace: 30,
              ),
              Transform.translate(
                offset: const Offset(0, -20),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: RColors.card,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: RColors.shadow,
                  ),
                  child: Row(
                    children: [
                      _Segment(
                        label: 'Prenotati',
                        count: upcomingReservations.length,
                        active: _selectedSegment == 0,
                        onTap: () => setState(() => _selectedSegment = 0),
                      ),
                      _Segment(
                        label: 'Disponibili',
                        count: checkExamProvider.allAppelliStudent.length,
                        active: _selectedSegment == 1,
                        onTap: () => setState(() => _selectedSegment = 1),
                      ),
                      _Segment(
                        label: 'Scaduti',
                        count: expiredReservations.length,
                        active: _selectedSegment == 2,
                        onTap: () => setState(() => _selectedSegment = 2),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                child: Builder(builder: (context) {
                  if (_selectedSegment == 1) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 4),
                                decoration: BoxDecoration(
                                  color: RColors.card,
                                  border: Border.all(color: RColors.line),
                                  borderRadius: BorderRadius.circular(13),
                                  boxShadow: RColors.shadow,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.search_rounded,
                                        size: 17, color: RColors.inkSoft),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: _searchController,
                                        onChanged: (v) =>
                                            setState(() => _searchQuery = v),
                                        style: RText.sans(
                                            size: 12.5, color: RColors.ink),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          border: InputBorder.none,
                                          hintText: 'Cerca un esame…',
                                          hintStyle: RText.sans(
                                              size: 12.5,
                                              color: RColors.inkSoft),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        if (isLoading && groupedAppelli.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 40),
                            child: Center(
                              child: CustomLoadingIndicator(
                                text: 'Caricamento appelli…',
                                myColor: RColors.azzurroDeep,
                              ),
                            ),
                          )
                        else if (errorMessage != null && groupedAppelli.isEmpty)
                          _EmptyState(
                            icon: Icons.error_outline_rounded,
                            title: 'Non è stato possibile caricare gli appelli',
                            message: errorMessage,
                          )
                        else if (filteredGrouped.isEmpty)
                          const _EmptyState(
                            icon: Icons.event_busy_rounded,
                            title: 'Nessun appello disponibile',
                            message:
                                'Al momento non ci sono appelli aperti per i tuoi corsi.',
                          )
                        else
                          for (final entry in filteredGrouped.entries)
                            _CourseGroupCard(
                              examName: entry.key,
                              appelli: entry.value,
                              onBook: _handlePrenotazione,
                            ),
                      ],
                    );
                  }

                  if (_selectedSegment == 0) {
                    if (upcomingReservations.isEmpty) {
                      return const _EmptyState(
                        icon: Icons.event_note_outlined,
                        title: 'Nessuna prenotazione attiva',
                        message:
                            'Le prenotazioni effettuate compariranno qui, ordinate per data.',
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final r in upcomingReservations)
                          _ReservationRow(reservation: r),
                      ],
                    );
                  }

                  if (expiredReservations.isEmpty) {
                    return const _EmptyState(
                      icon: Icons.history_rounded,
                      title: 'Nessun appello scaduto',
                      message:
                          'Qui compaiono gli appelli prenotati la cui data è già passata.',
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final r in expiredReservations)
                        _ReservationRow(reservation: r, expired: true),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: RNavBar(
        current: RNavTab.appelli,
        onTap: (tab) => handleRNavTap(context, RNavTab.appelli, tab),
      ),
    );
  }

  Future<void> _loadAppelliForced() async {
    _isInitialized = false;
    await _loadAppelli(forceRefresh: true);
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? RColors.azzurroDeep : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text('$count',
                  style: RText.fraunces(
                    size: 15,
                    weight: FontWeight.w700,
                    color: active ? RColors.goldSoft : RColors.ink,
                  )),
              const SizedBox(height: 2),
              Text(label,
                  style: RText.sans(
                    size: 11,
                    weight: FontWeight.w700,
                    color: active ? Colors.white : RColors.inkSoft,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyState(
      {required this.icon, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RColors.line),
      ),
      child: Column(
        children: [
          Icon(icon, size: 34, color: RColors.inkSoft),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: RText.fraunces(size: 15, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(message,
              textAlign: TextAlign.center,
              style:
                  RText.sans(size: 12, color: RColors.inkSoft, height: 1.4)),
        ],
      ),
    );
  }
}

class _CourseGroupCard extends StatefulWidget {
  final String examName;
  final List<CheckAppello> appelli;
  final ValueChanged<CheckAppello> onBook;

  const _CourseGroupCard({
    required this.examName,
    required this.appelli,
    required this.onBook,
  });

  @override
  State<_CourseGroupCard> createState() => _CourseGroupCardState();
}

class _CourseGroupCardState extends State<_CourseGroupCard> {
  static const int _collapsedCount = 2;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final appelli = widget.appelli;
    final hasMore = appelli.length > _collapsedCount;
    final visibleCount =
        _expanded || !hasMore ? appelli.length : _collapsedCount;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RColors.line),
        boxShadow: RColors.shadow,
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              gradient: LinearGradient(
                colors: [RColors.azzurroPale, RColors.card],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: RColors.azzurroDeep,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.menu_book_rounded,
                      size: 16, color: RColors.goldSoft),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.examName,
                          style:
                              RText.fraunces(size: 14, weight: FontWeight.w600)),
                      if (appelli.first.docenteCompleto != null)
                        Text(appelli.first.docenteCompleto!,
                            style: RText.sans(
                                size: 10.5, color: RColors.inkSoft)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (int i = 0; i < visibleCount; i++)
            _AppelloRow(
              appello: appelli[i],
              isFirst: i == 0,
              label: i == 0 ? 'Prima data disponibile' : 'Data disponibile',
              onBook: () => widget.onBook(appelli[i]),
            ),
          if (hasMore)
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(18)),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: RColors.line)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _expanded
                          ? 'Mostra meno'
                          : 'Mostra altre ${appelli.length - _collapsedCount} date',
                      style: RText.sans(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: RColors.azzurroDeep),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: RColors.azzurroDeep,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AppelloRow extends StatelessWidget {
  final CheckAppello appello;
  final bool isFirst;
  final String label;
  final VoidCallback onBook;

  const _AppelloRow({
    required this.appello,
    required this.isFirst,
    required this.label,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final parsedDate = _safeParseDate(appello.dataFine ?? appello.dataEsame);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: RColors.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isFirst ? RColors.gold : RColors.goldPale,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: parsedDate != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${parsedDate.day}',
                          style: RText.fraunces(
                            size: 16,
                            weight: FontWeight.w700,
                            color: isFirst ? Colors.white : RColors.gold,
                          )),
                      Text(_monthShort(parsedDate.month),
                          style: RText.sans(
                            size: 8,
                            weight: FontWeight.w700,
                            color: isFirst ? Colors.white : RColors.gold,
                          )),
                    ],
                  )
                : Icon(Icons.event,
                    size: 18, color: isFirst ? Colors.white : RColors.gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: RText.sans(
                        size: 11, weight: FontWeight.w700, color: RColors.ink)),
                if (isFirst)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: RColors.sageSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('Aperto',
                          style: RText.sans(
                              size: 9,
                              weight: FontWeight.w700,
                              color: RColors.sage)),
                    ),
                  ),
              ],
            ),
          ),
          InkWell(
            onTap: onBook,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
              decoration: BoxDecoration(
                color: RColors.azzurroDeep,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('+ Prenota',
                  style: RText.sans(
                      size: 11, weight: FontWeight.w700, color: Colors.white)),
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

class _ReservationRow extends StatelessWidget {
  final ReservationInfo reservation;
  final bool expired;

  const _ReservationRow({required this.reservation, this.expired = false});

  @override
  Widget build(BuildContext context) {
    final date = reservation.getDateTimeFromString();
    final dateLabel = date != null
        ? '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'
        : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RColors.line),
        boxShadow: RColors.shadow,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: expired ? RColors.line : RColors.sageSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              expired ? Icons.history_rounded : Icons.event_available_rounded,
              size: 18,
              color: expired ? RColors.inkSoft : RColors.sage,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reservation.nomeAppello ?? reservation.desApp ?? '',
                    style:
                        RText.fraunces(size: 13.5, weight: FontWeight.w600)),
                const SizedBox(height: 2),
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
}

DateTime? _safeParseDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final trimmed = raw.trim();
  try {
    return DateTime.tryParse(trimmed) ??
        _tryFormats(trimmed, ['yyyy/MM/dd HH:mm', 'dd/MM/yyyy', 'yyyy/MM/dd']);
  } catch (_) {
    return null;
  }
}

DateTime? _tryFormats(String value, List<String> patterns) {
  for (final p in patterns) {
    try {
      return DateFormat(p).parseStrict(value);
    } catch (_) {
      continue;
    }
  }
  return null;
}


class _ExamDetailChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ExamDetailChip({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.primaryDarkColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScrollableDialogMessage extends StatelessWidget {
  final String message;

  const _ScrollableDialogMessage(this.message);

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 220),
      child: SingleChildScrollView(
        child: Text(message),
      ),
    );
  }
}
