import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/widget/ServicesWidget/AppointmentsWidget/single_appointment_card.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../main.dart';
import '../../../provider/exam_provider.dart';

enum FilterType { past, upcoming }

class ReservationListWidget extends StatelessWidget {
  static const bool _useModernReservationListUi = true;
  final String searchQuery;
  final FilterType filterType;

  const ReservationListWidget({
    super.key,
    required this.searchQuery,
    required this.filterType,
  });

  @override
  Widget build(BuildContext context) {
    // Ottieni tutte le informazioni sulle prenotazioni dal provider
    final reservations =
        Provider.of<ExamDataProvider>(context).allReservationInfo;
    final now = DateTime.now();
    final pastCutoff = DateTime(now.year, now.month - 3, now.day);

    // Filtra le prenotazioni in base alla query di ricerca e al tipo di filtro (passato o futuro)
    final filteredReservations = reservations!.where((reservation) {
      final isMatch = reservation.nomeAppello
              ?.toLowerCase()
              .contains(searchQuery.toLowerCase()) ??
          false;

      final reservationDate = _parseReservationDate(reservation.dataEsa);

      // Determina se la prenotazione è passata o futura
      final normalizedReservationDate =
          reservationDate == null ? null : _normalizeDate(reservationDate);
      final isPast = normalizedReservationDate != null &&
          !normalizedReservationDate.isBefore(pastCutoff);
      final isUpcoming = reservationDate != null &&
          (reservationDate.isAfter(now) ||
              reservationDate.isAtSameMomentAs(now));

      // Restituisce il risultato del filtro in base al tipo specificato
      if (filterType == FilterType.past) {
        return isMatch && isPast;
      } else {
        return isMatch && isUpcoming;
      }
    }).toList();

    final hiddenPastReservationsCount = filterType == FilterType.past
        ? reservations.where((reservation) {
            final isMatch = reservation.nomeAppello
                    ?.toLowerCase()
                    .contains(searchQuery.toLowerCase()) ??
                false;
            final reservationDate = _parseReservationDate(reservation.dataEsa);
            final normalizedReservationDate = reservationDate == null
                ? null
                : _normalizeDate(reservationDate);
            return isMatch &&
                normalizedReservationDate != null &&
                normalizedReservationDate.isBefore(pastCutoff);
          }).length
        : 0;

    // Messaggi di testo e icone per il caso in cui non ci siano prenotazioni
    String emptyMessage = '';
    IconData emptyIcon;
    if (filterType == FilterType.past) {
      emptyMessage =
          AppLocalizations.of(context).translate('no_past_reservations');
      emptyIcon = Icons.history;
    } else {
      emptyMessage =
          AppLocalizations.of(context).translate('no_upcoming_reservations');
      emptyIcon = Icons.event;
    }

    // Restituisce il widget principale, decorato e contenente la lista di prenotazioni filtrate
    if (!_useModernReservationListUi) {
      return _buildLegacyList(
          context, filteredReservations, emptyMessage, emptyIcon);
    }

    return Container(
      color: const Color(0xFFF4F8FC),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        children: [
          if (filterType == FilterType.past)
            _PastReservationsNote(
              hiddenCount: hiddenPastReservationsCount,
            ),
          Expanded(
            child: filteredReservations.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          emptyIcon,
                          size: 44,
                          color: AppColors.primaryColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          emptyMessage,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDarkColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      0,
                      4,
                      0,
                      MediaQuery.paddingOf(context).bottom + 112,
                    ),
                    children: [
                      ...filteredReservations.map((reservation) {
                        return Container(
                          margin: const EdgeInsets.symmetric(
                              vertical: 6.0, horizontal: 6),
                          child: SingleAppointmentCard(
                            iconData: Icons.school,
                            reservation: reservation,
                            canCancel: filterType == FilterType.upcoming,
                          ),
                        );
                      }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  DateTime? _parseReservationDate(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return null;

    final value = rawDate.trim();
    final parsedIso = DateTime.tryParse(value.replaceAll('/', '-'));
    if (parsedIso != null) return parsedIso;

    try {
      return DateFormat('yyyy/MM/dd HH:mm').parseStrict(value);
    } catch (_) {}

    try {
      return DateFormat('yyyy-MM-dd HH:mm').parseStrict(value);
    } catch (_) {}

    try {
      return DateFormat('yyyy/MM/dd').parseStrict(value);
    } catch (_) {}

    try {
      return DateFormat('yyyy-MM-dd').parseStrict(value);
    } catch (_) {}

    return null;
  }

  DateTime _normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  Widget _buildLegacyList(
    BuildContext context,
    List<dynamic> filteredReservations,
    String emptyMessage,
    IconData emptyIcon,
  ) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.blueGradient,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(8.0),
      // Controlla se la lista filtrata è vuota e mostra un messaggio appropriato
      child: filteredReservations.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    emptyIcon,
                    size: 50,
                    color: AppColors.backgroundColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    emptyMessage,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.backgroundColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(
                0,
                4,
                0,
                MediaQuery.paddingOf(context).bottom + 112,
              ),
              // Aggiungi ListView per rendere la lista verticale scorrevole
              children: [
                // Mappa ogni prenotazione filtrata a un widget di visualizzazione
                ...filteredReservations.map((reservation) {
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 5.0),
                    padding: const EdgeInsets.all(5.0),
                    child: SingleAppointmentCard(
                      iconData: Icons.school,
                      reservation: reservation,
                      canCancel: filterType == FilterType.upcoming,
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

class _PastReservationsNote extends StatelessWidget {
  final int hiddenCount;

  const _PastReservationsNote({required this.hiddenCount});

  @override
  Widget build(BuildContext context) {
    if (hiddenCount <= 0) {
      return const SizedBox.shrink();
    }

    final localizations = AppLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryColor.withValues(alpha: 0.10),
            Colors.white,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryColor.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: AppColors.primaryColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              localizations.translate('past_reservations_note'),
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.3,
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
