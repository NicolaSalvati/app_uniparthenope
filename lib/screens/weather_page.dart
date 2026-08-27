import 'package:appuniparthenope/main.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_localizations.dart';
import '../model/weather_time_series_data.dart';
import '../provider/auth_provider.dart';
import '../provider/bottom_nav_bar_provider.dart';
import '../provider/weather_provider.dart';
import '../utilityFunctions/weather_function.dart';
import '../widget/ServicesWidget/WeatherWidget/download_card.dart';
import '../widget/bottom_nav_bar.dart';
import '../widget/bottom_nav_bar_prof.dart';
import '../widget/student_design.dart';

/// Meteo Parthenope riscritto da zero: testata blu dell'app, condizioni
/// attuali in evidenza, griglia di dettagli e striscia delle prossime ore.
class WeatherUniPage extends StatefulWidget {
  const WeatherUniPage({super.key});

  @override
  State<WeatherUniPage> createState() => _WeatherUniPageState();
}

class _WeatherUniPageState extends State<WeatherUniPage> {
  int _selezionato = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Nella navbar resta evidenziata la voce "Menu".
      Provider.of<BottomNavBarProvider>(context, listen: false).updateIndex(4);
    });
  }

  Future<void> _aggiorna() => WeatherFunctions.getWeather(context);

  /// Giorno + ora leggibili dal formato `yyyyMMddHH` dell'API meteo.
  String _quando(String? grezzo) {
    final testo = (grezzo ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (testo.length < 8) return '';
    final anno = int.tryParse(testo.substring(0, 4));
    final mese = int.tryParse(testo.substring(4, 6));
    final giorno = int.tryParse(testo.substring(6, 8));
    final ora = testo.length >= 10 ? testo.substring(8, 10) : null;
    if (anno == null || mese == null || giorno == null) return '';
    final loc = AppLocalizations.of(context);
    final giorni = [
      loc.translate('weekday_mon_abbr'),
      loc.translate('weekday_tue_abbr'),
      loc.translate('weekday_wed_abbr'),
      loc.translate('weekday_thu_abbr'),
      loc.translate('weekday_fri_abbr'),
      loc.translate('weekday_sat_abbr'),
      loc.translate('weekday_sun_abbr'),
    ];
    final data = DateTime(anno, mese, giorno);
    final etichetta = giorni[data.weekday - 1];
    return ora == null ? etichetta : '$etichetta $ora:00';
  }

  @override
  Widget build(BuildContext context) {
    final meteo = context.watch<WeatherDataProvider>();
    final serie = meteo.timeSeriesList;
    final luogo = meteo.placeName.replaceAll('Comune di ', '').trim();
    final grpDes =
        context.read<AuthProvider>().authenticatedUser?.user.grpDes ?? '';

    final indice =
        serie.isEmpty ? 0 : _selezionato.clamp(0, serie.length - 1).toInt();
    final Timesery? corrente = serie.isEmpty ? null : serie[indice];

    return StudentFrame(
      bottomNavigationBar: grpDes == 'Studenti'
          ? const BottomNavBarComponent()
          : const BottomNavBarProfComponent(),
      child: RefreshIndicator(
        color: AppColors.primaryColor,
        onRefresh: _aggiorna,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _testata(luogo, corrente),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 140),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (serie.isEmpty) ...[
                    const SizedBox(height: 40),
                    const StudentLoading(),
                    const SizedBox(height: 22),
                    StudentNote(
                      AppLocalizations.of(context).translate('weather_note_text'),
                      bold: AppLocalizations.of(context).translate('weather_note_bold'),
                    ),
                  ] else ...[
                    StudentSectionTitle(
                        AppLocalizations.of(context).translate('weather_current_details_title')),
                    _griglia(corrente!),
                    const SizedBox(height: 22),
                    StudentSectionTitle(
                        AppLocalizations.of(context).translate('weather_next_hours_title')),
                    SizedBox(
                      height: 138,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: serie.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, i) => _slot(serie[i], i, indice),
                      ),
                    ),
                    const SizedBox(height: 24),
                    StudentSectionTitle(
                        AppLocalizations.of(context).translate('weather_service_title')),
                    const Center(child: DownloadCard()),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Testata blu con temperatura grande e descrizione del cielo.
  Widget _testata(String luogo, Timesery? corrente) {
    final temperatura = corrente?.t2C;
    final descrizione = corrente?.text?.it ??
        AppLocalizations.of(context).translate('weather_forecast_updating');
    final icona =
        WeatherFunctions.getIconAssetPath((corrente?.icon ?? '').toString());

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.7, -1),
          end: Alignment(0.7, 1),
          colors: [AppColors.primaryDarkColor, AppColors.primaryColor],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // La freccia torna alla home (sezione raggiunta direttamente).
                  const StudentBackButton(),
                  const Spacer(),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _aggiorna,
                    child: Container(
                      margin: const EdgeInsets.only(top: 8),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: .16),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .22)),
                      ),
                      child: const Icon(Icons.refresh_rounded,
                          size: 17, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                AppLocalizations.of(context).translate('weather_header_label'),
                style: const TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w800,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                luogo.isEmpty ? 'Napoli' : luogo,
                style: displayStyle(
                  size: 26,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(24),
                      border:
                          Border.all(color: Colors.white.withValues(alpha: .22)),
                    ),
                    child: Image.asset(icona, fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          temperatura == null
                              ? '--\u00b0'
                              : '${temperatura.round()}\u00b0',
                          style: displayStyle(
                            size: 50,
                            weight: FontWeight.w700,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          descrizione,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Griglia 2x2 con umidita', vento, pressione e nuvolosita'.
  Widget _griglia(Timesery t) {
    final umidita = WeatherFunctions.calculateRelativeHumidity(t);
    final vento = t.ws10;
    final pressione = t.slp;
    final nuvole = t.clf;
    final loc = AppLocalizations.of(context);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _tessera(Icons.water_drop_outlined,
                  loc.translate('weather_humidity_label'),
                  '${umidita.toStringAsFixed(0)}%'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _tessera(Icons.air_rounded, loc.translate('weather_wind_label'),
                  vento == null ? '\u2013' : '${vento.toStringAsFixed(1)} m/s'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _tessera(Icons.speed_rounded,
                  loc.translate('weather_pressure_label'),
                  pressione == null ? '\u2013' : '${pressione.round()} hPa'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _tessera(Icons.filter_drama_outlined,
                  loc.translate('weather_cloudiness_label'),
                  nuvole == null ? '\u2013' : '${nuvole.round()}%'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tessera(IconData icona, String etichetta, String valore) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.lineColor),
          boxShadow: studentShadowSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primaryPaleColor,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icona, size: 18, color: AppColors.primaryDarkColor),
            ),
            const SizedBox(height: 12),
            Text(
              etichetta.toUpperCase(),
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w800,
                color: AppColors.inkFaint,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              valore,
              style: displayStyle(
                size: 18,
                weight: FontWeight.w700,
                color: AppColors.primaryDarkColor,
              ),
            ),
          ],
        ),
      );

  /// Colonnina delle prossime ore: si tocca per aggiornare la testata.
  Widget _slot(Timesery t, int indice, int attivo) {
    final scelto = indice == attivo;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selezionato = indice),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 94,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          gradient: scelto
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryDarkColor,
                    AppColors.primaryColor,
                  ],
                )
              : null,
          color: scelto ? null : AppColors.canvasColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: scelto ? Colors.transparent : AppColors.lineColor),
          boxShadow: scelto ? studentShadow : studentShadowSm,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _quando(t.dateTime?.toString()),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: .6,
                color: scelto ? Colors.white70 : AppColors.inkFaint,
              ),
            ),
            Image.asset(
              WeatherFunctions.getIconAssetPath((t.icon ?? '').toString()),
              width: 38,
              height: 38,
              fit: BoxFit.contain,
            ),
            Text(
              t.t2C == null ? '--\u00b0' : '${t.t2C!.round()}\u00b0',
              style: displayStyle(
                size: 18,
                weight: FontWeight.w700,
                color: scelto ? Colors.white : AppColors.primaryDarkColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
