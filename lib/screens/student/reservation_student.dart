import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/widget/ServicesWidget/AppointmentsWidget/reservation_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appuniparthenope/widget/custom_loading_indicator.dart';
import 'package:appuniparthenope/widget/navbar.dart';
import '../../main.dart';
import '../../provider/exam_provider.dart';
import '../../provider/bottom_nav_bar_provider.dart';
import '../../widget/ServicesWidget/AppointmentsWidget/reservation_list_view.dart';
import '../../widget/ServicesWidget/AppointmentsWidget/search_bar_reservation.dart';
import '../../widget/bottom_nav_bar.dart';
import '../../widget/student_design.dart';

class ReservationPage extends StatefulWidget {
  const ReservationPage({
    super.key,
  });

  @override
  State<ReservationPage> createState() => _ReservationPageState();
}

class _ReservationPageState extends State<ReservationPage>
    with SingleTickerProviderStateMixin {
  static const bool _useModernReservationUi = true;
  String searchQuery = '';
  TextEditingController searchController = TextEditingController();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Nessun selettore attivo - pagina esterna alle 3 principali
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<BottomNavBarProvider>(context, listen: false)
            .updateIndex(4); // Indice 4 = voce "Menu" della navbar
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Conta le prenotazioni future o gia' passate.
  int _conteggio(List<dynamic>? reservations, {required bool futuri}) {
    if (reservations == null) return 0;
    final oggi = DateTime.now();
    final limite = DateTime(oggi.year, oggi.month, oggi.day);
    return reservations.where((r) {
      final data = DateTime.tryParse((r.dataEsa ?? '').toString());
      if (data == null) return futuri;
      return futuri ? !data.isBefore(limite) : data.isBefore(limite);
    }).length;
  }

  /// Riquadro del riepilogo nella testata.
  Widget _riepilogo(String valore, String etichetta) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: .22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                valore,
                style: displayStyle(
                    size: 20, weight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                etichetta.toUpperCase(),
                style: const TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final reservations =
        Provider.of<ExamDataProvider>(context).allReservationInfo;

    final filteredReservations = reservations?.where((reservation) {
      final searchTextLower = searchQuery.toLowerCase();
      final courseNameLower = reservation.nomeAppello!.toLowerCase();
      return courseNameLower.contains(searchTextLower);
    }).toList();

    return Scaffold(
      extendBody: true,
      // La freccia in alto a sinistra riporta al pannello "Menu".
      appBar: NavbarComponent(
        onBack: () => studentBackToMenu(context),
      ),
      body: reservations == null
          ? Center(
              child: SizedBox(
                width: 200,
                height: 200,
                child: CustomLoadingIndicator(
                  text: AppLocalizations.of(context)
                      .translate('loading_reservation'),
                  slowText: AppLocalizations.of(context)
                      .translate('loading_reservation_slow'),
                  myColor: AppColors.primaryColor,
                ),
              ),
            )
          : Padding(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (_useModernReservationUi)
                    // Testata con riepilogo: prenotazioni in arrivo e passate.
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                      decoration: BoxDecoration(
                        gradient: AppColors.blueGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: studentShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.event_note_rounded,
                                  color: Colors.white, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  AppLocalizations.of(context)
                                      .translate('reservation'),
                                  style: displayStyle(
                                    size: 20,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _riepilogo(
                                '${_conteggio(reservations, futuri: true)}',
                                'In arrivo',
                              ),
                              const SizedBox(width: 10),
                              _riepilogo(
                                '${_conteggio(reservations, futuri: false)}',
                                'Sostenuti',
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else
                    const SizedBox(height: 14),
                  SearchBarReservationWidget(
                    controller: searchController,
                    onChanged: (query) {
                      setState(() {
                        searchQuery = query;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  if (searchQuery.isNotEmpty && filteredReservations != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${filteredReservations.length} ${AppLocalizations.of(context).translate('reservation_search_results')}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  ReservationTabBar(
                    tabController: _tabController,
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        ReservationListWidget(
                          searchQuery: searchQuery,
                          filterType: FilterType.past,
                        ),
                        ReservationListWidget(
                          searchQuery: searchQuery,
                          filterType: FilterType.upcoming,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: const BottomNavBarComponent(),
    );
  }
}
