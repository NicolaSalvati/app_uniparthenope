import 'dart:async';

import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/events_data.dart';
import 'package:appuniparthenope/model/teacherService/room_data.dart' as aule;
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/provider/rooms_provider.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Eventi Ateneo: calendarizzati per giorno (non piu' un elenco unico e
/// confuso) e con la sede indicata quando riconoscibile — non solo il nome
/// dell'aula, che da solo non dice dove si trova.
class EventiProfessorPage extends StatefulWidget {
  const EventiProfessorPage({super.key});

  @override
  State<EventiProfessorPage> createState() => _EventiProfessorPageState();
}

class _EventiProfessorPageState extends State<EventiProfessorPage> {
  String _query = '';
  bool _caricamento = true;
  bool _errore = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carica();
    });
  }

  Future<void> _carica() async {
    setState(() {
      _caricamento = true;
      _errore = false;
    });
    // Le aule servono anche qui: solo per risalire alla sede di un evento
    // dal nome dell'aula (l'API eventi non restituisce la sede).
    unawaited(StudentUtils.allRooms(context));
    final riuscito = await StudentUtils.allEvents(context);
    if (!mounted) return;
    setState(() {
      _caricamento = false;
      _errore = !riuscito;
    });
  }

  static const _mesi = [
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
  static const _mesiLunghi = [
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

  /// Risale alla sede (area) di un'aula incrociando il nome con le aule
  /// note lato Aule universitarie — l'unico modo, dato che l'API eventi non
  /// restituisce una sede.
  String? _sedeDiAula(String nomeAula, List<aule.AllTodayRooms>? sedi) {
    if (sedi == null || nomeAula.trim().isEmpty) return null;
    final cercato = nomeAula.trim().toLowerCase();
    for (final sede in sedi) {
      for (final s in sede.services ?? const <aule.Service>[]) {
        final nome = (s.room?.name ?? '').trim().toLowerCase();
        if (nome.isNotEmpty && nome == cercato) return sede.area;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tutti = context.watch<ExamDataProvider>().allEventsList;
    final sedi = context.watch<RoomsProvider>().rooms;
    final eventi = (tutti ?? const <EventsInfo>[])
        .where((e) => e.courseName.toLowerCase().contains(_query.toLowerCase()))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StudentHero(
            eyebrow: 'Servizi docente',
            title: 'Eventi Ateneo',
            bottomSpace: 30,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.lineColor),
                boxShadow: studentShadowSm,
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded,
                      size: 17, color: AppColors.inkFaint),
                  const SizedBox(width: 9),
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkColor),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'Cerca un evento…',
                        hintStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkFaint),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_caricamento)
                      const SizedBox(height: 280, child: StudentLoading())
                    else if (_errore)
                      StudentErrorState(
                        'Non è stato possibile caricare gli eventi.\nControlla la connessione e riprova.',
                        onRetry: _carica,
                      )
                    else if (eventi.isEmpty)
                      const StudentEmpty('Nessun evento trovato')
                    else
                      ..._sezioniPerGiorno(eventi, sedi),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Raggruppa gli eventi per giorno con un'intestazione (OGGI / DOMANI /
  /// data): prima erano tutti in un unico elenco continuo, difficile da
  /// leggere quando gli eventi coprono settimane diverse.
  List<Widget> _sezioniPerGiorno(
      List<EventsInfo> eventi, List<aule.AllTodayRooms>? sedi) {
    final oggi = DateTime.now();
    final chiaveOggi = DateTime(oggi.year, oggi.month, oggi.day);
    final domani = chiaveOggi.add(const Duration(days: 1));

    final gruppi = <DateTime, List<EventsInfo>>{};
    for (final e in eventi) {
      final chiave = DateTime(e.start.year, e.start.month, e.start.day);
      gruppi.putIfAbsent(chiave, () => []).add(e);
    }
    final giorni = gruppi.keys.toList()..sort();

    final widgets = <Widget>[];
    for (final giorno in giorni) {
      final etichetta = giorno == chiaveOggi
          ? 'OGGI · ${giorno.day} ${_mesiLunghi[giorno.month - 1]}'
          : giorno == domani
              ? 'DOMANI · ${giorno.day} ${_mesiLunghi[giorno.month - 1]}'
              : '${giorno.day} ${_mesiLunghi[giorno.month - 1]} ${giorno.year}';
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 10),
        child: Row(
          children: [
            Text(
              etichetta.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
                color: AppColors.inkFaint,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
                child: Divider(
                    height: 1, thickness: 1, color: AppColors.lineColor)),
          ],
        ),
      ));
      widgets.addAll(gruppi[giorno]!.map((e) => _eventoCard(e, sedi)));
    }
    return widgets;
  }

  Widget _eventoCard(EventsInfo e, List<aule.AllTodayRooms>? sedi) {
    final sede = _sedeDiAula(e.room.name, sedi);
    final luogo = sede == null ? e.room.name : '${e.room.name} · $sede';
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
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('${e.start.day}',
                    style: displayStyle(
                        size: 17,
                        weight: FontWeight.w700,
                        color: AppColors.primaryDarkColor,
                        height: 1)),
                Text(_mesi[e.start.month - 1],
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
                Text(e.courseName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(size: 13.5, weight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('📍 $luogo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft)),
                Text('🕐 ${_ora(e.start)} – ${_ora(e.end)}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDarkColor)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text('${e.room.capacity.toInt()}',
                  style: displayStyle(
                      size: 12.5,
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
      ),
    );
  }

  String _ora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
