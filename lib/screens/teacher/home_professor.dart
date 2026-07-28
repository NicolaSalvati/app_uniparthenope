import 'dart:async';

import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/teacherService/room_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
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
/// ai servizi del docente — settimana in corso, impegni di oggi (dalle aule
/// del giorno) e scorciatoie ad Aule/Corsi.
class HomeProfessorPage extends StatefulWidget {
  const HomeProfessorPage({super.key});

  @override
  State<HomeProfessorPage> createState() => _HomeProfessorPageState();
}

class _HomeProfessorPageState extends State<HomeProfessorPage> {
  @override
  void initState() {
    super.initState();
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
  }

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
    final user = auth.authenticatedUser?.user;
    if (user == null) {
      return const StudentFrame(child: StudentLoading());
    }

    final name =
        toCamelCase('${user.firstName ?? ''} ${user.lastName ?? ''}'.trim());
    final docenteId = user.docenteId?.toString() ?? user.id?.toString() ?? '—';

    // "Impegni di oggi": tra tutte le aule di oggi, solo quelle assegnate a
    // questo docente (match sul cognome nel campo `prof` restituito
    // dall'API, l'unico identificativo testuale disponibile lato aule).
    final cognome = (user.lastName ?? '').trim().toLowerCase();
    final impegni = <Service>[];
    if (rooms != null && cognome.isNotEmpty) {
      for (final sede in rooms) {
        for (final s in sede.services ?? const <Service>[]) {
          if ((s.prof ?? '').toLowerCase().contains(cognome)) {
            impegni.add(s);
          }
        }
      }
      impegni.sort((a, b) {
        if (a.start == null || b.start == null) return 0;
        return a.start!.compareTo(b.start!);
      });
    }

    final oggi = DateTime.now();
    final giorniSettimana = List.generate(
      7,
      (i) => oggi.subtract(Duration(days: oggi.weekday - 1 - i)),
    );
    const nomiGiorni = ['LUN', 'MAR', 'MER', 'GIO', 'VEN', 'SAB', 'DOM'];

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
                            child: _giornoCard(
                              nomiGiorni[i],
                              giorniSettimana[i].day.toString(),
                              oggi.day == giorniSettimana[i].day &&
                                  oggi.month == giorniSettimana[i].month,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    StudentSectionTitle(
                      'Impegni di oggi',
                      action: 'Aule →',
                      onAction: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AuleProfessorPage()),
                      ),
                    ),
                    if (rooms == null)
                      const SizedBox(height: 140, child: StudentLoading())
                    else if (impegni.isEmpty)
                      const StudentEmpty('Nessun impegno per oggi')
                    else
                      for (final s in impegni.take(4)) _impegnoCard(s),
                    const SizedBox(height: 20),
                    const StudentSectionTitle('Servizi'),
                    Row(
                      children: [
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

  Widget _giornoCard(String nome, String numero, bool oggi) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: oggi ? AppColors.primaryDarkColor : Colors.white,
          border: oggi ? null : Border.all(color: AppColors.lineColor),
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

  String _ora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
