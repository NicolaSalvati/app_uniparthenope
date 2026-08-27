import 'package:flutter/material.dart';
import 'package:appuniparthenope/widget/ServicesWidget/EventWidget/seat_availability.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/app_localizations.dart';

class RoomsCard extends StatelessWidget {
  final String title;
  final String profLabel;
  final String profValue;

  final String aula;
  final String descrizioneAula;
  final String dateI;
  final String timeI;
  final String dateF;
  final String timeF;
  final int totalSeats;
  final int occupiedSeats;

  const RoomsCard({
    super.key,
    required this.title,
    required this.profLabel,
    required this.profValue,
    required this.aula,
    required this.descrizioneAula,
    required this.dateI,
    required this.timeI,
    required this.dateF,
    required this.timeF,
    required this.totalSeats,
    required this.occupiedSeats,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primaryColor,
      elevation: 9,
      margin: const EdgeInsets.all(14.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(
              color: Colors.white,
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text:
                        '\u2022 ${AppLocalizations.of(context).translate('reservation_room')}: ',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: '$aula ($descrizioneAula)',
                    style: TextStyle(
                      color: AppColors.detailsColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '\u2022 $profLabel',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: profValue,
                    style: TextStyle(
                      color: AppColors.detailsColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '\u2022 ${AppLocalizations.of(context).translate('room_start_label')}: ',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text: dateI,
                        style: TextStyle(
                          color: AppColors.detailsColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '\u2022 ${AppLocalizations.of(context).translate('time_colum')}: ',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text: timeI,
                        style: TextStyle(
                          color: AppColors.detailsColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '\u2022 ${AppLocalizations.of(context).translate('room_end_label')}: ',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text: dateF,
                        style: TextStyle(
                          color: AppColors.detailsColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '\u2022 ${AppLocalizations.of(context).translate('time_colum')}: ',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text: timeF,
                        style: TextStyle(
                          color: AppColors.detailsColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '${AppLocalizations.of(context).translate('room_seats_label')}:',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(
                    width: 10), // Aggiunge uno spazio tra il testo e il cerchio
                SizedBox(
                  width: 50, // Imposta la larghezza desiderata
                  height: 50, // Imposta l'altezza desiderata
                  child: ProgressiveCircleSeat(
                    totalSeats: totalSeats,
                    availableSeats: occupiedSeats,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
