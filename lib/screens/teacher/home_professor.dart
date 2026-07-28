import 'dart:async';

import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/teacherService/course_professor_data.dart';
import 'package:appuniparthenope/model/teacherService/personal_schedule_entry.dart';
import 'package:appuniparthenope/model/teacherService/room_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/professor_provider.dart';
import 'package:appuniparthenope/provider/professor_schedule_provider.dart';
import 'package:appuniparthenope/provider/rooms_provider.dart';
import 'package:appuniparthenope/screens/teacher/aule_professor_page.dart';
import 'package:appuniparthenope/screens/teacher/corsi_professor_page.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/professor_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Home Docente: stessa struttura della Home studente (header fisso, dock
/// bianco con l'identita', sezioni che scorrono sotto) applicata ai dati e
/// ai servizi del docente — settimana selezionabile (con orario personale
/// componibile dal docente, dato che nessuna API lo fornisce), impegni del
/// giorno scelto e scorciatoie ai servizi.
class HomeProfessorPage extends StatefulWidget {
  const HomeProfessorPage({super.key});

  @override
  State<HomeProfessorPage> createState() => _HomeProfessorPageState();
}

class _HomeProfessorPageState extends State<HomeProfessorPage> {
  /// Indice 0..6 nella settimana mostrata (0 = lunedì); parte dal giorno
  /// corrente.
  late int _giornoSelezionato;

  @override
  void initState() {
    super.initState();
    _giornoSelezionato = DateTime.now().weekday - 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>().authenticatedUser;
    if (auth == null) return;
    final user = auth.user;
    unawaited(AuthUtilsFunction.userImg(context));
    unawaited(ProfessorUtils.professorSession(context, user));
    unawaited(ProfessorUtils.allCourseProfessor(context, user));
    unawaited(StudentUtils.allRooms(context));
    await context.read<ProfessorScheduleProvider>().carica(_scopeKey(user));
  }

  String _scopeKey(dynamic user) =>
      user.docenteId?.toString() ?? user.id?.toString() ?? 'docente';

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 13) return 'Buongiorno,';
    if (hour < 18) return 'Buon pomeriggio,';
    return 'Buonasera,';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final rooms = context.watch<RoomsProvider>().rooms;
    final orarioProvider = context.watch<ProfessorScheduleProvider>();
    final corsi = context.watch<ProfessorDataProvider>().allCourseProfessor;
    final user = auth.authenticatedUser?.user;
    if (user == null) {
      return const StudentFrame(child: StudentLoading());
    }

    final name =
        toCamelCase('${user.firstName ?? ''} ${user.lastName ?? ''}'.trim());
    final docenteId = user.docenteId?.toString() ?? user.id?.toString() ?? '—';

    final oggi = DateTime.now();
    final giorniSettimana = List.generate(
      7,
      (i) => oggi.subtract(Duration(days: oggi.weekday - 1 - i)),
    );
    const nomiGiorni = ['LUN', 'MAR', 'MER', 'GIO', 'VEN', 'SAB', 'DOM'];
    final giornoScelto = giorniSettimana[_giornoSelezionato];
    final eOggi = _giornoSelezionato == oggi.weekday - 1;

    // "Impegni" del giorno scelto: se e' oggi, arriva anche il dato reale
    // dalle Aule (match sul cognome nel campo `prof`, unico identificativo
    // testuale che l'API delle aule restituisce); per gli altri giorni le
    // Aule non hanno dati (l'API e' "solo oggi"), quindi si vede solo
    // l'orario che il docente si e' composto da solo.
    final cognome = (user.lastName ?? '').trim().toLowerCase();
    final impegniReali = <Service>[];
    if (eOggi && rooms != null && cognome.isNotEmpty) {
      for (final sede in rooms) {
        for (final s in sede.services ?? const <Service>[]) {
          if ((s.prof ?? '').toLowerCase().contains(cognome)) {
            impegniReali.add(s);
          }
        }
      }
      impegniReali.sort((a, b) {
        if (a.start == null || b.start == null) return 0;
        return a.start!.compareTo(b.start!);
      });
    }
    final orarioPersonale = orarioProvider.perGiorno(_giornoSelezionato + 1);

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: _greeting,
            title: name.isEmpty ? 'Docente' : name,
            back: false,
            height: 168,
            bottomSpace: 32,
            titleGap: 0,
            topSpace: 0,
            trailing: SizedBox(
              width: 62,
              height: 0,
              child: OverflowBox(
                maxHeight: 200,
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: const Offset(0, 18),
                  child: StudentProfileAvatar(
                    image: auth.profileImage,
                    radius: 30,
                  ),
                ),
              ),
            ),
          ),
          StudentDock(
            child: StudentIdStrip(cells: [
              ['ID docente', docenteId],
              ['Ruolo', 'Docente'],
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StudentSectionTitle('Questa settimana'),
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _giornoSelezionato = i),
                              child: _giornoCard(
                                nomiGiorni[i],
                                giorniSettimana[i].day.toString(),
                                oggi.day == giorniSettimana[i].day &&
                                    oggi.month == giorniSettimana[i].month,
                                i == _giornoSelezionato,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    StudentSectionTitle(
                      eOggi ? 'Impegni di oggi' : 'Impegni del giorno',
                      action: 'Aggiungi +',
                      onAction: () => _apriFormOrario(context, user,
                          corsi ?? const <CourseProfessorInfo>[]),
                    ),
                    if (!eOggi)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          '${_mesiLunghi(giornoScelto)} — solo il tuo orario personalizzato: le aule dell\'ateneo mostrano solo la giornata di oggi.',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoft),
                        ),
                      ),
                    if (eOggi && rooms == null)
                      const SizedBox(height: 100, child: StudentLoading())
                    else if (impegniReali.isEmpty && orarioPersonale.isEmpty)
                      const StudentEmpty('Nessun impegno per questo giorno')
                    else ...[
                      for (final s in impegniReali.take(4)) _impegnoCard(s),
                      for (final v in orarioPersonale)
                        _vocePersonaleCard(context, user, v),
                    ],
                    const SizedBox(height: 20),
                    const StudentSectionTitle('Servizi'),
                    Row(
                      children: [
                        Expanded(
                          child: StudentQuickAction(
                            icon: Icons.contact_page_outlined,
                            label: 'Tessera',
                            onTap: () => Navigator.pushNamed(
                                context, '/qrCodeProfessor'),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: StudentQuickAction(
                            icon: Icons.meeting_room_outlined,
                            label: 'Aule',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const AuleProfessorPage()),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: StudentQuickAction(
                            icon: Icons.menu_book_outlined,
                            label: 'Corsi',
                            green: true,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const CorsiProfessorPage()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _mesiNomi = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];
  String _mesiLunghi(DateTime d) => '${d.day} ${_mesiNomi[d.month - 1]}';

  Widget _giornoCard(String nome, String numero, bool oggi, bool selezionato) =>
      Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: oggi ? AppColors.primaryDarkColor : Colors.white,
          border: Border.all(
            color: selezionato
                ? AppColors.primaryDarkColor
                : (oggi ? AppColors.primaryDarkColor : AppColors.lineColor),
            width: selezionato && !oggi ? 1.6 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: studentShadowSm,
        ),
        child: Column(
          children: [
            Text(nome,
                style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: oggi
                        ? Colors.white.withValues(alpha: .65)
                        : AppColors.inkSoft)),
            const SizedBox(height: 4),
            Text(numero,
                style: displayStyle(
                    size: 15,
                    weight: FontWeight.w700,
                    color: oggi ? Colors.white : AppColors.inkColor)),
          ],
        ),
      );

  Widget _impegnoCard(Service s) {
    final start = s.start;
    final day = start == null ? '--' : start.day.toString();
    const mesi = [
      'GEN',
      'FEB',
      'MAR',
      'APR',
      'MAG',
      'GIU',
      'LUG',
      'AGO',
      'SET',
      'OTT',
      'NOV',
      'DIC',
    ];
    final month = start == null ? '' : mesi[start.month - 1];
    final orario = (s.start != null && s.end != null)
        ? '${_ora(s.start!)} – ${_ora(s.end!)}'
        : '';
    final aula = s.room?.name ?? 'Aula';
    final posti = s.room?.capacity;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryPaleColor,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(day,
                    style: displayStyle(
                        size: 17,
                        weight: FontWeight.w700,
                        color: AppColors.primaryDarkColor,
                        height: 1)),
                Text(month,
                    style: const TextStyle(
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
                Text(s.courseName ?? 'Impegno',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(size: 13.5, weight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('📍 $aula',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft)),
                if (orario.isNotEmpty)
                  Text('🕐 $orario',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDarkColor)),
              ],
            ),
          ),
          if (posti != null) ...[
            const SizedBox(width: 8),
            Column(
              children: [
                Text('$posti',
                    style: displayStyle(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppColors.greenColor)),
                const Text('posti',
                    style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Voce di orario composta a mano dal docente: stesso linguaggio visivo
  /// degli impegni reali, con un'etichetta che ne chiarisce l'origine e un
  /// modo per rimuoverla.
  Widget _vocePersonaleCard(
      BuildContext context, dynamic user, PersonalScheduleEntry v) {
    String ora(int minuti) =>
        '${(minuti ~/ 60).toString().padLeft(2, '0')}:${(minuti % 60).toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryMidColor),
        boxShadow: studentShadowSm,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.greenPale,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.edit_calendar_rounded,
                size: 20, color: AppColors.greenColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.corso,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(size: 13.5, weight: FontWeight.w700)),
                const SizedBox(height: 3),
                if (v.aula.trim().isNotEmpty)
                  Text('📍 ${v.aula}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft)),
                Text('🕐 ${ora(v.oraInizioMinuti)} – ${ora(v.oraFineMinuti)}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDarkColor)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context
                .read<ProfessorScheduleProvider>()
                .rimuovi(_scopeKey(user), v.id),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close_rounded,
                  size: 18, color: AppColors.inkFaint),
            ),
          ),
        ],
      ),
    );
  }

  String _ora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  void _apriFormOrario(
      BuildContext context, dynamic user, List<CourseProfessorInfo> corsi) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FormOrarioPersonale(
        giornoIniziale: _giornoSelezionato + 1,
        corsi: corsi,
        onSalva: (voce) => context
            .read<ProfessorScheduleProvider>()
            .aggiungi(_scopeKey(user), voce),
      ),
    );
  }
}

/// Form per comporre una voce dell'orario personale: giorno, corso (tra
/// quelli assegnati, se disponibili), aula libera e fascia oraria.
class _FormOrarioPersonale extends StatefulWidget {
  final int giornoIniziale;
  final List<CourseProfessorInfo> corsi;
  final void Function(PersonalScheduleEntry) onSalva;

  const _FormOrarioPersonale({
    required this.giornoIniziale,
    required this.corsi,
    required this.onSalva,
  });

  @override
  State<_FormOrarioPersonale> createState() => _FormOrarioPersonaleState();
}

class _FormOrarioPersonaleState extends State<_FormOrarioPersonale> {
  static const _nomiGiorni = [
    'Lunedì',
    'Martedì',
    'Mercoledì',
    'Giovedì',
    'Venerdì',
    'Sabato',
    'Domenica',
  ];

  late int _giorno;
  String? _corsoScelto;
  final _corsoLiberoController = TextEditingController();
  final _aulaController = TextEditingController();
  TimeOfDay _inizio = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _fine = const TimeOfDay(hour: 11, minute: 0);

  @override
  void initState() {
    super.initState();
    _giorno = widget.giornoIniziale;
    if (widget.corsi.isNotEmpty) {
      _corsoScelto = widget.corsi.first.adDes;
    }
  }

  @override
  void dispose() {
    _corsoLiberoController.dispose();
    _aulaController.dispose();
    super.dispose();
  }

  Future<void> _scegliOra(bool inizio) async {
    final scelto = await showTimePicker(
      context: context,
      initialTime: inizio ? _inizio : _fine,
    );
    if (scelto == null) return;
    setState(() {
      if (inizio) {
        _inizio = scelto;
      } else {
        _fine = scelto;
      }
    });
  }

  void _salva() {
    final corso = widget.corsi.isEmpty
        ? _corsoLiberoController.text.trim()
        : (_corsoScelto ?? '').trim();
    if (corso.isEmpty) {
      showStudentToast(context, 'Indica il corso per questa fascia oraria',
          icon: Icons.error_outline_rounded, warning: true);
      return;
    }
    final inizioMinuti = _inizio.hour * 60 + _inizio.minute;
    final fineMinuti = _fine.hour * 60 + _fine.minute;
    if (fineMinuti <= inizioMinuti) {
      showStudentToast(context, 'L\'orario di fine deve essere dopo l\'inizio',
          icon: Icons.error_outline_rounded, warning: true);
      return;
    }
    widget.onSalva(PersonalScheduleEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      weekday: _giorno,
      corso: corso,
      aula: _aulaController.text.trim(),
      oraInizioMinuti: inizioMinuti,
      oraFineMinuti: fineMinuti,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        decoration: const BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: AppColors.lineColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Text('Aggiungi al tuo orario',
                  style: displayStyle(size: 17, weight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text(
                'Nessuna API fornisce l\'orario delle sessioni: componilo tu in base ai tuoi corsi.',
                style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 18),
              const Text('GIORNO',
                  style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkFaint)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var g = 1; g <= 7; g++)
                    GestureDetector(
                      onTap: () => setState(() => _giorno = g),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: _giorno == g
                              ? AppColors.primaryDarkColor
                              : Colors.white,
                          border: Border.all(
                              color: _giorno == g
                                  ? AppColors.primaryDarkColor
                                  : AppColors.lineColor),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(_nomiGiorni[g - 1],
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _giorno == g
                                    ? Colors.white
                                    : AppColors.inkColor)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const Text('CORSO',
                  style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkFaint)),
              const SizedBox(height: 8),
              if (widget.corsi.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.lineColor),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _corsoScelto,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      items: widget.corsi
                          .map((c) => DropdownMenuItem(
                                value: c.adDes,
                                child: Text(c.adDes ?? 'Corso',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _corsoScelto = v),
                    ),
                  ),
                )
              else
                TextField(
                  controller: _corsoLiberoController,
                  decoration: InputDecoration(
                    hintText: 'Nome del corso',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.lineColor),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              const Text('AULA (facoltativo)',
                  style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkFaint)),
              const SizedBox(height: 8),
              TextField(
                controller: _aulaController,
                decoration: InputDecoration(
                  hintText: 'Es. Aula 7 · Via Acton',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.lineColor),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _campoOra('Inizio', _inizio, () => _scegliOra(true)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _campoOra('Fine', _fine, () => _scegliOra(false)),
                  ),
                ],
              ),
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
                  child: const Text('Salva',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _campoOra(String etichetta, TimeOfDay ora, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.lineColor),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(etichetta.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 9,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkFaint)),
              const SizedBox(height: 4),
              Text(
                '${ora.hour.toString().padLeft(2, '0')}:${ora.minute.toString().padLeft(2, '0')}',
                style: displayStyle(size: 16, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
}
