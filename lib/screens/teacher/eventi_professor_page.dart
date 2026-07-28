import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/events_data.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Eventi Ateneo: prenotazioni aula/eventi di oggi con ricerca, come nel
/// mockup "Eventi Ateneo" — stesso linguaggio visivo delle card appelli.
class EventiProfessorPage extends StatefulWidget {
  const EventiProfessorPage({super.key});

  @override
  State<EventiProfessorPage> createState() => _EventiProfessorPageState();
}

class _EventiProfessorPageState extends State<EventiProfessorPage> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      StudentUtils.allEvents(context);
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

  @override
  Widget build(BuildContext context) {
    final tutti = context.watch<ExamDataProvider>().allEventsList;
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
                    if (tutti == null)
                      const SizedBox(height: 280, child: StudentLoading())
                    else if (eventi.isEmpty)
                      const StudentEmpty('Nessun evento trovato')
                    else
                      for (final e in eventi) _eventoCard(e),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _eventoCard(EventsInfo e) {
    final occupati = (e.room.capacity - e.room.availability)
        .clamp(0, e.room.capacity)
        .toInt();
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
                Text('📍 ${e.room.name}',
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
              Text('$occupati/${e.room.capacity.toInt()}',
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
