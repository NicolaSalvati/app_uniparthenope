import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/teacherService/room_data.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';

/// Dettaglio di una sede: aule con un'attivita' oggi, orario e occupazione.
class AulaDetailPage extends StatelessWidget {
  final AllTodayRooms sede;
  const AulaDetailPage({super.key, required this.sede});

  @override
  Widget build(BuildContext context) {
    final servizi = [...sede.services ?? const <Service>[]]..sort((a, b) {
        if (a.start == null || b.start == null) return 0;
        return a.start!.compareTo(b.start!);
      });

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: 'Aule universitarie',
            title: sede.area ?? 'Sede',
            bottomSpace: 30,
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 130),
                child: servizi.isEmpty
                    ? const StudentEmpty('Nessuna aula con attività oggi')
                    : Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.lineColor),
                          boxShadow: studentShadowSm,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < servizi.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: AppColors.lineColor),
                              _roomRow(servizi[i]),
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
  }

  Widget _roomRow(Service s) {
    final room = s.room;
    final capacity = room?.capacity;
    // `availability` e' letta come posti liberi residui: capienza - liberi
    // da' l'occupazione mostrata nel badge (es. "78/78" = aula piena).
    final occupati = (capacity != null && room?.availability != null)
        ? capacity - room!.availability!
        : null;
    final pieno = capacity != null &&
        occupati != null &&
        capacity > 0 &&
        occupati >= capacity;
    final pct = (capacity != null && capacity > 0 && occupati != null)
        ? (occupati / capacity).clamp(0.0, 1.0)
        : null;
    final orario = (s.start != null && s.end != null)
        ? '🕐 ${_ora(s.start!)} – ${_ora(s.end!)}'
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(room?.name ?? 'Aula',
                    style: displayStyle(size: 13, weight: FontWeight.w700)),
              ),
              if (capacity != null && occupati != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: pieno
                        ? AppColors.primaryPaleColor
                        : AppColors.greenPale,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('$occupati/$capacity',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: pieno
                            ? AppColors.primaryDarkColor
                            : AppColors.greenColor,
                      )),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(s.courseName ?? room?.description ?? 'Attività didattica',
              style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft)),
          if (orario.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(orario,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDarkColor)),
          ],
          if (pct != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 4,
                child: Stack(
                  children: [
                    Container(color: AppColors.lineColor),
                    FractionallySizedBox(
                      widthFactor: pct,
                      child: Container(
                          color: pieno
                              ? AppColors.primaryDarkColor
                              : AppColors.greenColor),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _ora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
