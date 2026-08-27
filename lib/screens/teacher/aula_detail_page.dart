import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/teacherService/room_data.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';

/// Dettaglio di una sede: aule con un'attivita' oggi, orario e stato reale
/// (in corso ora / programmata / libera) — predisposto per una futura
/// prenotazione/cancellazione quando ci sara' un'API dedicata.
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
            eyebrow: AppLocalizations.of(context).translate('classroom_label'),
            title: sede.area ??
                AppLocalizations.of(context).translate('location_fallback'),
            bottomSpace: 30,
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 130),
                child: servizi.isEmpty
                    ? StudentEmpty(AppLocalizations.of(context)
                        .translate('no_rooms_activity_today'))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final s in servizi) _roomCard(context, s)
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roomCard(BuildContext context, Service s) {
    final room = s.room;
    final capacity = room?.capacity;
    final orario = (s.start != null && s.end != null)
        ? '🕐 ${_ora(s.start!)} – ${_ora(s.end!)}'
        : '';

    // Stato reale ricavabile dai dati che l'API fornisce davvero (orario
    // dell'attivita' rispetto ad adesso), non un conteggio presenze finto.
    final now = DateTime.now();
    final inCorso = s.start != null &&
        s.end != null &&
        now.isAfter(s.start!) &&
        now.isBefore(s.end!);
    final concluso = s.end != null && now.isAfter(s.end!);

    final String statoTesto = inCorso
        ? AppLocalizations.of(context).translate('status_in_progress')
        : concluso
            ? AppLocalizations.of(context).translate('status_activity_ended')
            : AppLocalizations.of(context).translate('status_scheduled');
    final Color statoColore = inCorso
        ? AppColors.primaryDarkColor
        : concluso
            ? AppColors.inkSoft
            : AppColors.greenColor;
    final Color statoSfondo = inCorso
        ? AppColors.primaryPaleColor
        : concluso
            ? AppColors.lineColor
            : AppColors.greenPale;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                    room?.name ?? AppLocalizations.of(context).translate('rooms'),
                    style: displayStyle(size: 14, weight: FontWeight.w700)),
              ),
              if (capacity != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPaleColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                      '$capacity ${AppLocalizations.of(context).translate('seats_label')}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDarkColor,
                      )),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
              s.courseName ??
                  room?.description ??
                  AppLocalizations.of(context)
                      .translate('teaching_activity_fallback'),
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft)),
          const SizedBox(height: 8),
          Row(
            children: [
              if (orario.isNotEmpty)
                Text(orario,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDarkColor)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: statoSfondo,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(statoTesto,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: statoColore)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: inCorso
                  ? null
                  : () => showStudentToast(
                        context,
                        AppLocalizations.of(context)
                            .translate('room_booking_coming_soon'),
                        icon: Icons.schedule_rounded,
                        warning: true,
                      ),
              style: OutlinedButton.styleFrom(
                foregroundColor:
                    inCorso ? AppColors.inkFaint : AppColors.primaryDarkColor,
                side: BorderSide(
                    color: inCorso
                        ? AppColors.lineColor
                        : AppColors.primaryMidColor),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
              ),
              icon: Icon(
                  inCorso
                      ? Icons.lock_clock_rounded
                      : Icons.event_available_rounded,
                  size: 16),
              label: Text(
                inCorso ? 'Aula occupata ora' : 'Prenota questa fascia',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _ora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
