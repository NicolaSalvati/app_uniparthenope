import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/teacherService/room_data.dart';
import 'package:appuniparthenope/provider/rooms_provider.dart';
import 'package:appuniparthenope/screens/teacher/aula_detail_page.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Panoramica sedi: una card per area/edificio con il numero di aule con
/// un'attivita' registrata oggi, come nel mockup "Aule · Panoramica sedi".
class AuleProfessorPage extends StatefulWidget {
  const AuleProfessorPage({super.key});

  @override
  State<AuleProfessorPage> createState() => _AuleProfessorPageState();
}

class _AuleProfessorPageState extends State<AuleProfessorPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      StudentUtils.allRooms(context);
    });
  }

  int _auleAttive(AllTodayRooms sede) => (sede.services ?? const <Service>[])
      .map((s) => s.room?.name)
      .where((n) => n != null && n.isNotEmpty)
      .toSet()
      .length;

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<RoomsProvider>().rooms;

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StudentHero(
            eyebrow: 'Servizi docente',
            title: 'Aule universitarie',
            bottomSpace: 30,
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (rooms == null)
                      const SizedBox(height: 280, child: StudentLoading())
                    else if (rooms.isEmpty)
                      const StudentEmpty('Nessuna sede disponibile')
                    else
                      for (final sede in rooms) _sedeCard(sede),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sedeCard(AllTodayRooms sede) {
    final attive = _auleAttive(sede);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AulaDetailPage(sede: sede)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryDarkColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.apartment_rounded,
                    size: 20, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sede.area ?? 'Sede',
                        style:
                            displayStyle(size: 14.5, weight: FontWeight.w600)),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: attive > 0
                            ? AppColors.greenPale
                            : AppColors.lineColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        attive > 0
                            ? '● $attive aul${attive == 1 ? 'a attiva' : 'e attive'} oggi'
                            : 'Nessuna attività oggi',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: attive > 0
                              ? AppColors.greenColor
                              : AppColors.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: AppColors.inkFaint),
            ],
          ),
        ),
      ),
    );
  }
}
