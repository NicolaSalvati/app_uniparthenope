import 'dart:async';
import 'dart:io';

import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/service/api_professor_exam_service.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:appuniparthenope/widget/student_pickers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// Appelli d'esame del docente: legge ed edita gli appelli del Calendario
/// Esami di ESSE3 tramite `/v3/professors/me/{teachings,exam-sessions}`.
/// Visibile solo dalla Home Docente — solo a un account già autenticato
/// come docente — le API restano comunque protette da X-API-Key + Bearer
/// come tutte le altre.
///
/// Gli insegnamenti arrivano da `teachings()` (pagina "Lista Attività" di
/// ESSE3, che elenca ogni insegnamento con il proprio aaId corretto) invece
/// che dalla vecchia API v1 `professor/getCourses/{aaId}`: quest'ultima va
/// interrogata indovinando l'anno giusto, e a inizio anno accademico
/// restituisce lista vuota finché l'ateneo non pubblica la nuova didattica.
class AppelliProfessorTestPage extends StatefulWidget {
  const AppelliProfessorTestPage({super.key});

  @override
  State<AppelliProfessorTestPage> createState() =>
      _AppelliProfessorTestPageState();
}

class _AppelliProfessorTestPageState extends State<AppelliProfessorTestPage> {
  final _service = ProfessorExamSessionsService();
  List<Map<String, dynamic>> _insegnamenti = [];
  Map<String, dynamic>? _corso;
  List<Map<String, dynamic>> _appelli = [];
  bool _caricamentoInsegnamenti = true;
  bool _caricamentoAppelli = false;
  String? _errore;

  String? get _userId =>
      context.read<AuthProvider>().authenticatedUser?.user.userId;
  String? get _password => context.read<AuthProvider>().password;

  int get _numAperti => _appelli
      .where((a) => _statoIscrizioni(a) == 'in_corso')
      .length;
  int get _numIscrittiTot => _appelli.fold<int>(
      0, (s, a) => s + (_campo(a, ['iscrizioni', 'iscritti']) as int? ?? 0));

  Object? _campo(Map<String, dynamic> m, List<String> percorso) {
    dynamic corrente = m;
    for (final chiave in percorso) {
      if (corrente is! Map) return null;
      corrente = corrente[chiave];
    }
    return corrente;
  }

  String _statoIscrizioni(Map<String, dynamic> a) =>
      _campo(a, ['iscrizioni', 'stato', 'code']) as String? ?? 'sconosciuto';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _caricaInsegnamenti();
    });
  }

  Future<void> _caricaInsegnamenti() async {
    final userId = _userId;
    final password = _password;
    if (userId == null || password == null) {
      setState(() {
        _caricamentoInsegnamenti = false;
        _errore = AppLocalizations.of(context).translate('login_again_message');
      });
      return;
    }
    setState(() {
      _caricamentoInsegnamenti = true;
      _errore = null;
    });
    final result = await _service.teachings(userId: userId, password: password);
    if (!mounted) return;
    setState(() {
      _caricamentoInsegnamenti = false;
      if (result.isSuccess) {
        _insegnamenti = result.data!;
        _corso ??= _insegnamenti.isNotEmpty ? _insegnamenti.first : null;
      } else {
        _errore = result.errorMessage;
      }
    });
    if (_corso != null) unawaited(_elenco());
  }

  Future<void> _elenco() async {
    final corso = _corso;
    final userId = _userId;
    final password = _password;
    if (corso == null || userId == null || password == null) return;
    setState(() {
      _caricamentoAppelli = true;
      _errore = null;
    });
    final result = await _service.list(
      userId: userId,
      password: password,
      cdsId: corso['cdsId'] as int,
      adId: corso['adId'] as int,
      aaId: corso['aaId'] as int,
    );
    if (!mounted) return;
    setState(() {
      _caricamentoAppelli = false;
      if (result.isSuccess) {
        _appelli = (result.data!['items'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
      } else {
        _appelli = [];
        _errore = result.errorMessage;
      }
    });
  }

  Future<void> _apriSelettoreCorso() async {
    final scelto = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SheetSelezionaCorso(
          insegnamenti: _insegnamenti, selezionato: _corso),
    );
    if (scelto == null) return;
    setState(() {
      _corso = scelto;
      _appelli = [];
    });
    unawaited(_elenco());
  }

  Future<void> _nuovoAppello() async {
    final corso = _corso;
    if (corso == null) {
      showStudentToast(context,
          AppLocalizations.of(context).translate('select_teaching_first'),
          icon: Icons.error_outline_rounded, warning: true);
      return;
    }
    final userId = _userId;
    final password = _password;
    if (userId == null || password == null) return;

    final dati = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FormAppello(
        service: _service,
        userId: userId,
        password: password,
        cdsId: corso['cdsId'] as int,
        adId: corso['adId'] as int,
        aaId: corso['aaId'] as int,
      ),
    );
    if (dati == null) return;

    setState(() => _caricamentoAppelli = true);
    final result = await _service.create(
      userId: userId,
      password: password,
      cdsId: corso['cdsId'] as int,
      adId: corso['adId'] as int,
      aaId: corso['aaId'] as int,
      tipoProva: dati['tipoProva'] as String,
      appello: dati['appello'] as Map<String, dynamic>,
    );
    if (!mounted) return;
    if (result.isSuccess) {
      final dryRun = result.data!['dryRun'] == true;
      showStudentToast(
        context,
        dryRun
            ? AppLocalizations.of(context).translate('dry_run_validated_no_write')
            : AppLocalizations.of(context).translate('exam_created_success'),
        icon: Icons.check_circle_outline_rounded,
      );
      await _elenco();
    } else {
      setState(() => _caricamentoAppelli = false);
      showStudentToast(context,
          result.errorMessage ?? AppLocalizations.of(context).translate('unknown_error'),
          icon: Icons.error_outline_rounded, warning: true);
    }
  }

  Future<void> _modificaAppello(Map<String, dynamic> appello) async {
    final corso = _corso;
    if (corso == null) return;
    final userId = _userId;
    final password = _password;
    if (userId == null || password == null) return;

    final dati = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FormAppello(
        service: _service,
        userId: userId,
        password: password,
        cdsId: corso['cdsId'] as int,
        adId: corso['adId'] as int,
        aaId: corso['aaId'] as int,
        esistente: appello,
        onElimina: () => _eliminaAppello(appello),
      ),
    );
    if (dati == null) return;

    setState(() => _caricamentoAppelli = true);
    final result = await _service.update(
      userId: userId,
      password: password,
      appId: appello['appId'] as int,
      cdsId: corso['cdsId'] as int,
      adId: corso['adId'] as int,
      aaId: corso['aaId'] as int,
      tipoProva: dati['tipoProva'] as String,
      appello: dati['appello'] as Map<String, dynamic>,
    );
    if (!mounted) return;
    if (result.isSuccess) {
      final dryRun = result.data!['dryRun'] == true;
      showStudentToast(
        context,
        dryRun
            ? AppLocalizations.of(context).translate('dry_run_validated_no_write')
            : AppLocalizations.of(context).translate('exam_updated_success'),
        icon: Icons.check_circle_outline_rounded,
      );
      await _elenco();
    } else {
      setState(() => _caricamentoAppelli = false);
      showStudentToast(context,
          result.errorMessage ?? AppLocalizations.of(context).translate('unknown_error'),
          icon: Icons.error_outline_rounded, warning: true);
    }
  }

  Future<void> _eliminaAppello(Map<String, dynamic> appello) async {
    final corso = _corso;
    final userId = _userId;
    final password = _password;
    if (corso == null || userId == null || password == null) return;
    final result = await _service.delete(
      userId: userId,
      password: password,
      appId: appello['appId'] as int,
      cdsId: corso['cdsId'] as int,
      adId: corso['adId'] as int,
      aaId: corso['aaId'] as int,
    );
    if (!mounted) return;
    if (result.isSuccess) {
      final dryRun = result.data!['dryRun'] == true;
      showStudentToast(
        context,
        dryRun
            ? AppLocalizations.of(context).translate('dry_run_validated_no_delete')
            : AppLocalizations.of(context).translate('exam_deleted_success'),
        icon: Icons.check_circle_outline_rounded,
      );
      await _elenco();
    } else {
      showStudentToast(context,
          result.errorMessage ?? AppLocalizations.of(context).translate('unknown_error'),
          icon: Icons.error_outline_rounded, warning: true);
    }
  }

  Future<void> _visualizzaIscritti(Map<String, dynamic> appello) async {
    final corso = _corso;
    final userId = _userId;
    final password = _password;
    if (corso == null || userId == null || password == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PaginaIscritti(
          service: _service,
          userId: userId,
          password: password,
          appId: appello['appId'] as int,
          cdsId: corso['cdsId'] as int,
          adId: corso['adId'] as int,
          aaId: corso['aaId'] as int,
          descrizione: appello['descrizione'] as String? ??
              AppLocalizations.of(context).translate('exam_fallback'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final corso = _corso;
    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: loc.translate('teacher_services_label'),
            title: loc.translate('exam_sessions_title_short'),
            bottomSpace: 32,
          ),
          StudentDock(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _insegnamenti.isEmpty ? null : _apriSelettoreCorso,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        _badgeIniziali(corso?['adDes'] as String?),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                corso?['adDes'] as String? ??
                                    loc.translate('select_teaching'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: displayStyle(
                                    size: 13, weight: FontWeight.w700),
                              ),
                              if (corso != null)
                                Text(
                                  '${corso['cdsDes'] ?? ''} · a.a. ${corso['aaId']}/${(corso['aaId'] as int) + 1}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.inkFaint),
                                ),
                            ],
                          ),
                        ),
                        Icon(Icons.unfold_more_rounded,
                            size: 18, color: AppColors.inkFaint),
                      ],
                    ),
                  ),
                ),
                if (corso != null && _appelli.isNotEmpty) ...[
                  Divider(height: 1, thickness: 1, color: AppColors.lineColor),
                  StudentIdStrip(cells: [
                    [loc.translate('appelli_label'), '${_appelli.length}'],
                    [loc.translate('open_label'), '$_numAperti'],
                    [loc.translate('enrolled_count'), '$_numIscrittiTot'],
                  ]),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _elenco,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 140),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StudentSectionTitle(loc.translate('appelli_label'),
                          action: loc.translate('new_action_label'),
                          onAction: _nuovoAppello),
                      if (_caricamentoInsegnamenti || _caricamentoAppelli)
                        const SizedBox(height: 200, child: StudentLoading())
                      else if (_errore != null)
                        StudentErrorState(_errore!,
                            onRetry: corso == null
                                ? _caricaInsegnamenti
                                : _elenco)
                      else if (corso == null)
                        StudentEmpty(loc.translate('no_teaching_available'))
                      else if (_appelli.isEmpty)
                        StudentEmpty(
                            loc.translate('no_exam_sessions_this_teaching'),
                            icon: Icons.event_busy_rounded)
                      else
                        for (final appello in _appelli) _appelloCard(appello),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeIniziali(String? nome) {
    final parole = (nome ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final iniziali = parole.take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryPaleColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(iniziali.isEmpty ? '—' : iniziali,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkColor)),
    );
  }

  /// Mesi abbreviati (3 lettere maiuscole): non puo' essere una `const`
  /// perche' la traduzione richiede il [BuildContext].
  List<String> _mesi(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return [
      loc.translate('month_abbr_jan'), loc.translate('month_abbr_feb'),
      loc.translate('month_abbr_mar'), loc.translate('month_abbr_apr'),
      loc.translate('month_abbr_may'), loc.translate('month_abbr_jun'),
      loc.translate('month_abbr_jul'), loc.translate('month_abbr_aug'),
      loc.translate('month_abbr_sep'), loc.translate('month_abbr_oct'),
      loc.translate('month_abbr_nov'), loc.translate('month_abbr_dec'),
    ];
  }

  Widget _appelloCard(Map<String, dynamic> appello) {
    final data = appello['data'] as String?;
    DateTime? dt;
    if (data != null) {
      try {
        dt = DateTime.parse(data);
      } catch (_) {}
    }
    final loc = AppLocalizations.of(context);
    final stato = _statoIscrizioni(appello);
    final statoColore = switch (stato) {
      'in_corso' => AppColors.greenColor,
      'chiuso' => AppColors.inkFaint,
      _ => AppColors.primaryDarkColor,
    };
    final statoLabel = switch (stato) {
      'in_corso' => loc.translate('registration_in_progress_status'),
      'chiuso' => loc.translate('registration_closed_status'),
      'non_aperto' => loc.translate('not_yet_open_status'),
      _ => loc.translate('not_planned_status'),
    };
    final iscritti = _campo(appello, ['iscrizioni', 'iscritti']) as int? ?? 0;
    final tipoProva = appello['tipoProva'] as String? ?? 'PF';
    final modificabile =
        (appello['permessi'] as Map<String, dynamic>?)?['modificabile'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: StudentCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: modificabile ? () => _modificaAppello(appello) : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryPaleColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: dt == null
                      ? Icon(Icons.event_rounded,
                          size: 20, color: AppColors.primaryDarkColor)
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('${dt.day}',
                                style: displayStyle(
                                    size: 17,
                                    weight: FontWeight.w700,
                                    color: AppColors.primaryDarkColor,
                                    height: 1)),
                            Text(_mesi(context)[dt.month - 1],
                                style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryDarkColor)),
                          ],
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                                appello['descrizione'] as String? ??
                                    loc.translate('exam_fallback'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    displayStyle(size: 13.5, weight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 6),
                          StudentPill(
                              tipoProva == 'PP'
                                  ? loc.translate('partial_exam_label')
                                  : loc.translate('exam_fallback'),
                              green: tipoProva == 'PP'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (appello['ora'] != null || appello['luogo'] != null)
                        Row(
                          children: [
                            if (appello['ora'] != null) ...[
                              Icon(Icons.schedule_rounded,
                                  size: 12, color: AppColors.inkSoft),
                              const SizedBox(width: 3),
                              Text('${appello['ora']}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.inkSoft)),
                            ],
                            if (appello['ora'] != null && appello['luogo'] != null)
                              const SizedBox(width: 10),
                            if (appello['luogo'] != null) ...[
                              Icon(Icons.place_outlined,
                                  size: 12, color: AppColors.inkSoft),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text('${appello['luogo']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.inkSoft)),
                              ),
                            ],
                          ],
                        ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration:
                                BoxDecoration(color: statoColore, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(statoLabel,
                              style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: statoColore)),
                          const SizedBox(width: 8),
                          Text('· $iscritti ${loc.translate('enrolled_students_suffix')}',
                              style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkFaint)),
                        ],
                      ),
                      if (iscritti > 0) ...[
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => _visualizzaIscritti(appello),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.primaryPaleColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.people_alt_rounded,
                                    size: 14, color: AppColors.primaryDarkColor),
                                const SizedBox(width: 6),
                                Text(loc.translate('view_enrolled_list_action'),
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryDarkColor)),
                                const SizedBox(width: 4),
                                Icon(Icons.chevron_right_rounded,
                                    size: 15, color: AppColors.primaryDarkColor),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (modificabile && iscritti == 0) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppColors.inkFaint),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cassetto insegnamenti: gli account con molti anni di didattica (anche
/// oltre 25 insegnamenti) non possono scorrere un menu piatto — qui gli
/// anni accademici diventano intestazioni e una ricerca filtra per nome o
/// codice.
class _SheetSelezionaCorso extends StatefulWidget {
  final List<Map<String, dynamic>> insegnamenti;
  final Map<String, dynamic>? selezionato;

  const _SheetSelezionaCorso({required this.insegnamenti, this.selezionato});

  @override
  State<_SheetSelezionaCorso> createState() => _SheetSelezionaCorsoState();
}

class _SheetSelezionaCorsoState extends State<_SheetSelezionaCorso> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController
        .addListener(() => setState(() => _query = _searchController.text.trim().toLowerCase()));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _stesso(Map<String, dynamic> a, Map<String, dynamic>? b) =>
      b != null &&
      a['cdsId'] == b['cdsId'] &&
      a['adId'] == b['adId'] &&
      a['aaId'] == b['aaId'];

  Widget _badge(String? nome) {
    final parole = (nome ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final iniziali = parole.take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryPaleColor,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(iniziali.isEmpty ? '—' : iniziali,
          style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkColor)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final filtrati = widget.insegnamenti.where((c) {
      if (_query.isEmpty) return true;
      final testo =
          '${c['adDes']} ${c['adCode']} ${c['cdsDes']}'.toLowerCase();
      return testo.contains(_query);
    }).toList();

    final perAnno = <int, List<Map<String, dynamic>>>{};
    for (final c in filtrati) {
      perAnno.putIfAbsent(c['aaId'] as int, () => []).add(c);
    }
    final anni = perAnno.keys.toList()..sort((a, b) => b.compareTo(a));

    return SizedBox(
      height: MediaQuery.of(context).size.height * .8,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 5,
              margin: const EdgeInsets.only(top: 12, bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.lineColor,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(loc.translate('change_teaching_title'),
                      style: displayStyle(size: 18, weight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(
                      '${widget.insegnamenti.length} ${loc.translate('teachings_suffix')}',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkFaint)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: loc.translate('search_by_name_or_code_hint'),
                      prefixIcon: Icon(Icons.search_rounded,
                          size: 19, color: AppColors.inkFaint),
                      filled: true,
                      fillColor: AppColors.primaryPaleColor.withValues(alpha: .35),
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.lineColor),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  for (final anno in anni) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                          '${loc.translate('academic_year_short_prefix')} $anno/${anno + 1}',
                          style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDarkColor)),
                    ),
                    StudentListCard(children: [
                      for (final c in perAnno[anno]!)
                        StudentRow(
                          leading: _badge(c['adDes'] as String?),
                          title: c['adDes'] as String? ?? loc.translate('course_fallback'),
                          subtitle: c['cdsDes'] as String?,
                          trailing: _stesso(c, widget.selezionato)
                              ? Icon(Icons.check_circle_rounded,
                                  size: 18, color: AppColors.primaryDarkColor)
                              : null,
                          onTap: () => Navigator.pop(context, c),
                        ),
                    ]),
                    const SizedBox(height: 6),
                  ],
                  if (anni.isEmpty)
                    StudentEmpty(loc.translate('no_teaching_matches_search')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormAppello extends StatefulWidget {
  final ProfessorExamSessionsService service;
  final String userId;
  final String password;
  final int cdsId;
  final int adId;
  final int aaId;
  final Map<String, dynamic>? esistente;
  final Future<void> Function()? onElimina;

  const _FormAppello({
    required this.service,
    required this.userId,
    required this.password,
    required this.cdsId,
    required this.adId,
    required this.aaId,
    this.esistente,
    this.onElimina,
  });

  @override
  State<_FormAppello> createState() => _FormAppelloState();
}

class _FormAppelloState extends State<_FormAppello> {
  String _tipoProva = 'PF';
  late DateTime _dataAppello;
  late DateTime _iscrizioniDal;
  late DateTime _iscrizioniAl;
  late TimeOfDay _ora;
  late final TextEditingController _descrizioneController;
  late final TextEditingController _noteController;
  bool _eliminando = false;

  // Opzioni avanzate: valori reali ammessi da ESSE3 per questo
  // insegnamento, letti da GET /exam-sessions/form invece di indovinarli.
  bool _caricandoAvanzate = true;
  bool _avanzateAperte = false;
  bool _riservatoDocente = false;
  String? _tipoEsame;
  List<Map<String, String>> _opzioniTipoEsame = [];
  String? _partizionamento;
  List<Map<String, String>> _opzioniPartizionamento = [];

  bool get _modifica => widget.esistente != null;

  /// Sposta indietro fino al venerdì se cade di sabato o domenica: un
  /// appello non si può fissare nel weekend, quindi neanche la chiusura
  /// delle iscrizioni (che deve comunque precederlo) dovrebbe cadere li'.
  DateTime _giornoFeriale(DateTime d) {
    while (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
      d = d.subtract(const Duration(days: 1));
    }
    return d;
  }

  DateTime _prossimoGiornoFerialeUtile(DateTime d) {
    while (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  /// Ricalcola la finestra di iscrizione a partire dalla data dell'appello:
  /// dal giorno stesso in cui si crea l'appello, fino a 2 giorni prima
  /// (spostata al venerdì se cade nel weekend) — il docente non deve più
  /// scegliere queste due date a mano per il caso comune.
  void _ricalcolaFinestraIscrizioni() {
    final oggi = DateTime.now();
    _iscrizioniDal = DateTime(oggi.year, oggi.month, oggi.day);
    var chiusura = _giornoFeriale(
        _dataAppello.subtract(const Duration(days: 2)));
    if (chiusura.isBefore(_iscrizioniDal)) chiusura = _iscrizioniDal;
    _iscrizioniAl = chiusura;
  }

  @override
  void initState() {
    super.initState();
    final e = widget.esistente;
    _tipoProva = e?['tipoProva'] as String? ?? 'PF';
    _dataAppello = _prossimoGiornoFerialeUtile(
        _parseData(e?['data'] as String?) ??
            DateTime.now().add(const Duration(days: 30)));
    if (_modifica) {
      _iscrizioniDal = DateTime.now();
      _iscrizioniAl = DateTime.now().add(const Duration(days: 29));
    } else {
      _ricalcolaFinestraIscrizioni();
    }
    final oraStr = e?['ora'] as String?;
    _ora = oraStr != null && oraStr.contains(':')
        ? TimeOfDay(hour: int.parse(oraStr.split(':')[0]),
            minute: int.parse(oraStr.split(':')[1]))
        : const TimeOfDay(hour: 9, minute: 0);
    // Il valore di default localizzato si imposta in didChangeDependencies:
    // AppLocalizations.of(context) non e' disponibile ancora qui (richiede
    // un InheritedWidget non garantito prima del completamento di initState).
    _descrizioneController =
        TextEditingController(text: e?['descrizione'] as String? ?? '');
    _noteController = TextEditingController();
    unawaited(_caricaOpzioniAvanzate());
  }

  bool _descrizioneDiDefaultImpostata = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_descrizioneDiDefaultImpostata && _descrizioneController.text.isEmpty) {
      _descrizioneController.text =
          AppLocalizations.of(context).translate('default_exam_description');
    }
    _descrizioneDiDefaultImpostata = true;
  }

  Future<void> _caricaOpzioniAvanzate() async {
    final result = await widget.service.formFields(
      userId: widget.userId,
      password: widget.password,
      cdsId: widget.cdsId,
      adId: widget.adId,
      aaId: widget.aaId,
      tipoProva: _tipoProva,
      appId: widget.esistente?['appId'] as int?,
    );
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() => _caricandoAvanzate = false);
      return;
    }
    final campi = (result.data!['campi'] as Map<String, dynamic>?) ?? {};

    List<Map<String, String>> opzioniDi(String nome) {
      final campo = campi[nome] as Map<String, dynamic>?;
      final opzioni = (campo?['options'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      return opzioni
          .map((o) => {
                'value': '${o['value'] ?? ''}',
                'label': '${o['label'] ?? o['value'] ?? ''}',
              })
          .where((o) => o['value']!.isNotEmpty)
          .toList();
    }

    String? valoreCorrente(String nome) {
      final campo = campi[nome] as Map<String, dynamic>?;
      final valore = campo?['value'];
      return valore == null || valore == '' ? null : '$valore';
    }

    setState(() {
      _caricandoAvanzate = false;
      _opzioniTipoEsame = opzioniDi('tipoEsame');
      _opzioniPartizionamento = opzioniDi('partizionamento');
      _tipoEsame = valoreCorrente('tipoEsame');
      _partizionamento = valoreCorrente('partizionamento');
      final riservato = campi['riservatoDocente']?['value'];
      _riservatoDocente = riservato == true || riservato == 'true';
    });
  }

  DateTime? _parseData(String? iso) {
    if (iso == null) return null;
    try {
      return DateTime.parse(iso);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _descrizioneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Giorno/mese abbreviati in minuscolo (es. "lun 3 giu 2026"): stessi
  /// valori delle chiavi ALL-CAPS gia' tradotte altrove, solo minuscoli —
  /// "GEN".toLowerCase() e' "gen" in italiano e "jan" in inglese, quindi
  /// resta corretto in entrambe le lingue senza una chiave dedicata.
  String _leggibile(DateTime d) {
    final loc = AppLocalizations.of(context);
    const weekdayKeys = [
      'weekday_abbr_mon', 'weekday_abbr_tue', 'weekday_abbr_wed',
      'weekday_abbr_thu', 'weekday_abbr_fri', 'weekday_abbr_sat',
      'weekday_abbr_sun',
    ];
    const monthKeys = [
      'month_abbr_jan', 'month_abbr_feb', 'month_abbr_mar', 'month_abbr_apr',
      'month_abbr_may', 'month_abbr_jun', 'month_abbr_jul', 'month_abbr_aug',
      'month_abbr_sep', 'month_abbr_oct', 'month_abbr_nov', 'month_abbr_dec',
    ];
    final giorno = loc.translate(weekdayKeys[d.weekday - 1]).toLowerCase();
    final mese = loc.translate(monthKeys[d.month - 1]).toLowerCase();
    return '$giorno ${d.day} $mese ${d.year}';
  }

  Future<void> _scegliDataAppello() async {
    final scelta = await showStudentDatePicker(
      context: context,
      initialDate: _dataAppello,
      firstDate: _prossimoGiornoFerialeUtile(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      selectableDayPredicate: (d) =>
          d.weekday != DateTime.saturday && d.weekday != DateTime.sunday,
      helpText: AppLocalizations.of(context).translate('exam_date_no_weekend_hint'),
    );
    if (scelta == null) return;
    setState(() {
      _dataAppello = scelta;
      if (!_modifica) _ricalcolaFinestraIscrizioni();
    });
  }

  Future<void> _scegliData(DateTime iniziale, void Function(DateTime) onScelta) async {
    final scelta = await showStudentDatePicker(
      context: context,
      initialDate: iniziale,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      helpText: AppLocalizations.of(context).translate('select_date_label'),
    );
    if (scelta != null) setState(() => onScelta(scelta));
  }

  Future<void> _scegliOra() async {
    final scelta = await showStudentTimePicker(context: context, initialTime: _ora);
    if (scelta != null) setState(() => _ora = scelta);
  }

  void _salva() {
    Navigator.pop(context, {
      'tipoProva': _tipoProva,
      'appello': {
        'dataAppello': _iso(_dataAppello),
        'ora': _ora.hour.toString().padLeft(2, '0'),
        'minuti': _ora.minute.toString().padLeft(2, '0'),
        'iscrizioniDal': _iso(_iscrizioniDal),
        'iscrizioniAl': _iso(_iscrizioniAl),
        'descrizione': _descrizioneController.text.trim(),
        'note': _noteController.text.trim(),
        'riservatoDocente': _riservatoDocente,
        if (_tipoEsame != null) 'tipoEsame': _tipoEsame,
        if (_partizionamento != null) 'partizionamento': _partizionamento,
      },
    });
  }

  Future<void> _elimina() async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
          decoration: BoxDecoration(
            color: AppColors.canvasColor,
            borderRadius: BorderRadius.circular(22),
            boxShadow: studentShadowSm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.coralSoftColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.warning_rounded,
                    size: 26, color: AppColors.errorColor),
              ),
              const SizedBox(height: 16),
              Text(AppLocalizations.of(context).translate('delete_exam_confirm_title'),
                  textAlign: TextAlign.center,
                  style: displayStyle(size: 17, weight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).translate('delete_exam_confirm_message'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkSoft),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.errorColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(AppLocalizations.of(context).translate('delete_permanently_action')),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.inkColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    backgroundColor: AppColors.primaryPaleColor,
                  ),
                  child: Text(AppLocalizations.of(context).translate('annulla_button'),
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (conferma != true) return;
    setState(() => _eliminando = true);
    await widget.onElimina?.call();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44, height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.lineColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                        _modifica
                            ? AppLocalizations.of(context).translate('edit_exam_title')
                            : AppLocalizations.of(context).translate('new_exam_title'),
                        style: displayStyle(size: 18, weight: FontWeight.w800)),
                  ),
                  if (_modifica)
                    GestureDetector(
                      onTap: _eliminando ? null : _elimina,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: _eliminando
                            ? SizedBox(
                                width: 16, height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.errorColor))
                            : Icon(Icons.delete_outline_rounded,
                                size: 20, color: AppColors.errorColor),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (!_modifica) ...[
                StudentSegmented(
                  items: [
                    AppLocalizations.of(context).translate('exam_fallback'),
                    AppLocalizations.of(context).translate('partial_exam_label'),
                  ],
                  selected: _tipoProva == 'PP' ? 1 : 0,
                  onChanged: (i) => setState(() => _tipoProva = i == 1 ? 'PP' : 'PF'),
                ),
                const SizedBox(height: 16),
              ],
              _etichettaSezione(
                  AppLocalizations.of(context).translate('when_label'), Icons.event_rounded),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _cardCampo(
                      icon: Icons.calendar_today_rounded,
                      etichetta: AppLocalizations.of(context).translate('exam_date_label'),
                      valore: _leggibile(_dataAppello),
                      onTap: _scegliDataAppello,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _cardCampo(
                      icon: Icons.schedule_rounded,
                      etichetta: AppLocalizations.of(context).translate('time_label'),
                      valore:
                          '${_ora.hour.toString().padLeft(2, '0')}:${_ora.minute.toString().padLeft(2, '0')}',
                      onTap: _scegliOra,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _etichettaSezione(
                  AppLocalizations.of(context).translate('registration_window_label'),
                  Icons.how_to_reg_rounded),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _cardCampo(
                      icon: Icons.play_circle_outline_rounded,
                      etichetta: AppLocalizations.of(context).translate('from_label'),
                      valore: _leggibile(_iscrizioniDal),
                      onTap: () =>
                          _scegliData(_iscrizioniDal, (d) => _iscrizioniDal = d),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _cardCampo(
                      icon: Icons.stop_circle_outlined,
                      etichetta: AppLocalizations.of(context).translate('to_label'),
                      valore: _leggibile(_iscrizioniAl),
                      onTap: () =>
                          _scegliData(_iscrizioniAl, (d) => _iscrizioniAl = d),
                    ),
                  ),
                ],
              ),
              if (!_modifica) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    AppLocalizations.of(context).translate('registration_window_auto_hint'),
                    style: TextStyle(
                        fontSize: 10.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkFaint),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              _etichettaSezione(
                  AppLocalizations.of(context).translate('details_label'), Icons.notes_rounded),
              const SizedBox(height: 8),
              _campoTesto(AppLocalizations.of(context).translate('description_label'),
                  _descrizioneController),
              const SizedBox(height: 10),
              _campoTesto(AppLocalizations.of(context).translate('notes_optional_label'),
                  _noteController),
              const SizedBox(height: 16),
              _sezioneAvanzate(),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _salva,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(_modifica
                      ? AppLocalizations.of(context).translate('save_changes_action')
                      : AppLocalizations.of(context).translate('create_exam_action')),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _etichettaSezione(String testo, IconData icon) => Row(
        children: [
          Icon(icon, size: 14, color: AppColors.primaryDarkColor),
          const SizedBox(width: 6),
          Text(testo.toUpperCase(),
              style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkSoft)),
        ],
      );

  Widget _cardCampo({
    required IconData icon,
    required String etichetta,
    required String valore,
    required VoidCallback onTap,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.canvasColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.lineColor),
            boxShadow: studentShadowSm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 15, color: AppColors.primaryDarkColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(etichetta.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkFaint)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(valore,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: displayStyle(size: 14, weight: FontWeight.w700)),
            ],
          ),
        ),
      );

  Widget _campoTesto(String etichetta, TextEditingController controller) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etichetta.toUpperCase(),
              style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkFaint)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.canvasColor,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.lineColor),
              ),
            ),
          ),
        ],
      );

  /// Opzioni non essenziali (riservato al docente, tipo esame,
  /// partizionamento) collassate di default: i valori ammessi vengono da
  /// ESSE3 stesso (vedi [_caricaOpzioniAvanzate]), non da un elenco fisso.
  Widget _sezioneAvanzate() {
    final haOpzioni =
        _opzioniTipoEsame.isNotEmpty || _opzioniPartizionamento.isNotEmpty;
    return StudentCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _avanzateAperte = !_avanzateAperte),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, size: 16, color: AppColors.inkFaint),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(AppLocalizations.of(context).translate('advanced_options_label'),
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkColor)),
                  ),
                  if (_caricandoAvanzate)
                    SizedBox(
                      width: 14, height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.inkFaint),
                    )
                  else
                    AnimatedRotation(
                      turns: _avanzateAperte ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          size: 20, color: AppColors.inkFaint),
                    ),
                ],
              ),
            ),
          ),
          if (_avanzateAperte) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(AppLocalizations.of(context).translate('reserved_for_teacher_label'),
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkColor)),
                      ),
                      Switch(
                        value: _riservatoDocente,
                        activeTrackColor: AppColors.primaryDarkColor,
                        onChanged: (v) => setState(() => _riservatoDocente = v),
                      ),
                    ],
                  ),
                  if (_opzioniTipoEsame.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _dropdownAvanzato(
                      etichetta: AppLocalizations.of(context).translate('exam_type_label'),
                      valore: _tipoEsame,
                      opzioni: _opzioniTipoEsame,
                      onChanged: (v) => setState(() => _tipoEsame = v),
                    ),
                  ],
                  if (_opzioniPartizionamento.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _dropdownAvanzato(
                      etichetta: AppLocalizations.of(context).translate('partitioning_label'),
                      valore: _partizionamento,
                      opzioni: _opzioniPartizionamento,
                      onChanged: (v) => setState(() => _partizionamento = v),
                    ),
                  ],
                  if (!_caricandoAvanzate && !haOpzioni) ...[
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).translate('no_partitioning_available'),
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkFaint),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dropdownAvanzato({
    required String etichetta,
    required String? valore,
    required List<Map<String, String>> opzioni,
    required void Function(String?) onChanged,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etichetta.toUpperCase(),
              style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkFaint)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: valore,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.canvasColor,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.lineColor),
              ),
            ),
            items: opzioni
                .map((o) => DropdownMenuItem(
                      value: o['value'],
                      child: Text(o['label'] ?? o['value'] ?? '',
                          overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: onChanged,
          ),
        ],
      );
}

/// Elenco degli studenti iscritti a un appello: matricola, nominativo,
/// anno di frequenza, CFU ed esito eventuale.
class _PaginaIscritti extends StatefulWidget {
  final ProfessorExamSessionsService service;
  final String userId;
  final String password;
  final int appId;
  final int cdsId;
  final int adId;
  final int aaId;
  final String descrizione;

  const _PaginaIscritti({
    required this.service,
    required this.userId,
    required this.password,
    required this.appId,
    required this.cdsId,
    required this.adId,
    required this.aaId,
    required this.descrizione,
  });

  @override
  State<_PaginaIscritti> createState() => _PaginaIscrittiState();
}

class _PaginaIscrittiState extends State<_PaginaIscritti> {
  bool _caricamento = true;
  String? _errore;
  List<Map<String, dynamic>> _studenti = [];
  String? _dateAppello;
  bool _esportazione = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _carica());
  }

  Future<void> _carica() async {
    setState(() {
      _caricamento = true;
      _errore = null;
    });
    final result = await widget.service.enrollments(
      userId: widget.userId,
      password: widget.password,
      appId: widget.appId,
      cdsId: widget.cdsId,
      adId: widget.adId,
      aaId: widget.aaId,
    );
    if (!mounted) return;
    setState(() {
      _caricamento = false;
      if (result.isSuccess) {
        _studenti = (result.data!['items'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        _dateAppello = result.data!['dateAppello'] as String?;
      } else {
        _errore = result.errorMessage;
      }
    });
  }

  /// Scarica il PDF ufficiale (stessa intestazione Ateneo delle stampe
  /// ESSE3) e apre il foglio di condivisione del sistema: da lì il docente
  /// può salvarlo, stamparlo o inviarlo, esattamente come farebbe da
  /// ESSE3 stesso — non è un documento ricostruito lato app.
  Future<void> _esportaPdf() async {
    setState(() => _esportazione = true);
    final result = await widget.service.enrollmentsPdf(
      userId: widget.userId,
      password: widget.password,
      appId: widget.appId,
      cdsId: widget.cdsId,
      adId: widget.adId,
      aaId: widget.aaId,
    );
    if (!mounted) return;
    setState(() => _esportazione = false);
    if (!result.isSuccess) {
      showStudentToast(context,
          result.errorMessage ?? AppLocalizations.of(context).translate('export_error'),
          icon: Icons.error_outline_rounded, warning: true);
      return;
    }
    final cartella = await getTemporaryDirectory();
    final file = File('${cartella.path}/iscritti_appello_${widget.appId}.pdf');
    await file.writeAsBytes(result.data!);
    if (!mounted) return;
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path)],
      subject:
          '${AppLocalizations.of(context).translate('enrolled_students_share_subject_prefix')} ${widget.descrizione}',
    ));
  }

  @override
  Widget build(BuildContext context) => StudentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StudentHero(
              eyebrow: AppLocalizations.of(context).translate('teacher_services_label'),
              title: AppLocalizations.of(context).translate('enrolled_list_title'),
              bottomSpace: 28,
            ),
            StudentDock(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPaleColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.groups_rounded,
                        size: 18, color: AppColors.primaryDarkColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.descrizione,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: displayStyle(size: 14, weight: FontWeight.w700)),
                        if (_dateAppello != null)
                          Text(_dateAppello!,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkFaint)),
                      ],
                    ),
                  ),
                  if (!_caricamento && _errore == null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDarkColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('${_studenti.length}',
                          style: displayStyle(
                              size: 13, weight: FontWeight.w800, color: Colors.white)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _carica,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_caricamento)
                          const SizedBox(height: 240, child: StudentLoading())
                        else if (_errore != null)
                          StudentErrorState(_errore!, onRetry: _carica)
                        else if (_studenti.isEmpty)
                          StudentEmpty(
                              AppLocalizations.of(context).translate('no_enrolled_students'),
                              icon: Icons.people_outline_rounded)
                        else ...[
                          StudentCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                _intestazioneTabella(),
                                for (var i = 0; i < _studenti.length; i++)
                                  _rigaStudente(_studenti[i], i + 1,
                                      divider: i < _studenti.length - 1),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _esportazione ? null : _esportaPdf,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryDarkColor,
                                side: BorderSide(color: AppColors.primaryDarkColor),
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                              ),
                              icon: _esportazione
                                  ? SizedBox(
                                      width: 16, height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primaryDarkColor))
                                  : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                              label: Text(_esportazione
                                  ? AppLocalizations.of(context)
                                      .translate('preparing_pdf_label')
                                  : AppLocalizations.of(context)
                                      .translate('export_official_pdf_action')),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppLocalizations.of(context).translate('official_pdf_hint'),
                            style: TextStyle(
                                fontSize: 10, height: 1.3, color: AppColors.inkFaint),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _intestazioneTabella() => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Row(
          children: [
            SizedBox(
                width: 22,
                child: Text('#',
                    style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkFaint))),
            Expanded(
              child: Text(
                  AppLocalizations.of(context).translate('student_column_label'),
                  style: TextStyle(
                      fontSize: 9.5,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkFaint)),
            ),
            Text(AppLocalizations.of(context).translate('outcome_column_label'),
                style: TextStyle(
                    fontSize: 9.5,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkFaint)),
          ],
        ),
      );

  Widget _rigaStudente(Map<String, dynamic> s, int numero, {bool divider = true}) {
    final nominativo = (s['nominativo'] as String? ?? '').trim();
    final esito = (s['esito'] as String? ?? '').trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        border: divider
            ? Border(bottom: BorderSide(color: AppColors.lineColor))
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text('$numero',
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkFaint)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(toCamelCase(nominativo),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(size: 13, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                    '${s['matricola'] ?? ''} · ${s['annoFrequenza'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (esito.isNotEmpty)
            StudentPill(esito, green: true)
          else
            Text('—', style: TextStyle(color: AppColors.inkFaint)),
        ],
      ),
    );
  }
}
