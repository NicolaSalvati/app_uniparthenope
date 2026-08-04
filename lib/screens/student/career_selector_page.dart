import 'package:appuniparthenope/controller/auth_controller.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/user_data_login.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/check_exam_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/provider/taxes_provider.dart';
import 'package:appuniparthenope/utilityFunctions/exam_utils_function.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Schermata "Selettore Carriera".
///
/// I dati arrivano dal campo `trattiCarriera` restituito dalla chiamata
/// `GET https://api.uniparthenope.it/UniparthenopeApp/v1/login`: per ogni
/// carriera l'ateneo invia `cdsDes` (nome del corso), `matricola`,
/// `staStuDes` (Attivo/Cessato), gli identificativi `matId`, `stuId`, `cdsId`
/// e il nodo `dettaglioTratto` con `annoCorso`, `aaIscrId` e `tipoCorsoCod`.
///
/// Due modalita' d'uso:
/// * [selectionMode] = true -> mostrata subito dopo il login: restituisce con
///   `Navigator.pop` la chiave della carriera scelta.
/// * [selectionMode] = false -> aperta dal menu per cambiare carriera: azzera
///   libretto, appelli e tasse e ricarica la home sulla nuova carriera.
class CareerSelectorPage extends StatefulWidget {
  /// Chiave in SharedPreferences della carriera predefinita.
  static const String defaultCareerPrefKey = 'default_career_key';

  final List<Map<String, dynamic>>? careers;
  final bool selectionMode;

  const CareerSelectorPage({
    super.key,
    this.careers,
    this.selectionMode = false,
  });

  @override
  State<CareerSelectorPage> createState() => _CareerSelectorPageState();
}

class _CareerSelectorPageState extends State<CareerSelectorPage> {
  static const String defaultCareerPrefKey =
      CareerSelectorPage.defaultCareerPrefKey;

  String? _defaultKey;

  @override
  void initState() {
    super.initState();
    _loadDefault();
  }

  /// Legge dal telefono quale carriera e' stata segnata come predefinita.
  Future<void> _loadDefault() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _defaultKey = prefs.getString(defaultCareerPrefKey));
  }

  /// Elenco carriere: quelle passate dal login oppure quelle dell'utente
  /// gia' autenticato (quando la schermata si apre dal menu).
  List<Map<String, dynamic>> _careers(AuthProvider auth) {
    if (widget.careers != null) return widget.careers!;
    final user = auth.authenticatedUser?.user;
    if (user == null) return const [];
    return user.trattiCarriera.map((c) => c.toJson()).toList();
  }

  /// Attiva o disattiva la carriera predefinita (quella che si apre da sola).
  Future<void> _setDefault(Map<String, dynamic> career, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final key = AuthController.buildCareerSelectionKey(career);
    if (value) {
      await prefs.setString(defaultCareerPrefKey, key);
    } else {
      await prefs.remove(defaultCareerPrefKey);
    }
    if (!mounted) return;
    setState(() => _defaultKey = value ? key : null);
  }

  /// Entra nella carriera scelta.
  Future<void> _open(Map<String, dynamic> career) async {
    if (widget.selectionMode) {
      Navigator.pop(context, AuthController.buildCareerSelectionKey(career));
      return;
    }

    final auth = context.read<AuthProvider>();
    final exams = context.read<ExamDataProvider>();
    final appelli = context.read<CheckDateExamProvider>();
    final taxes = context.read<TaxesDataProvider>();

    auth.setSelectedCareer(TrattiCarriera.fromJson(career));
    exams.clearCareerData();
    appelli.clearAppelli();
    taxes.clearTaxes();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => StudentLoadingGate(
          title: 'Cambio carriera…',
          subtitle: 'Stiamo caricando i tuoi dati',
          nextRoute: '/homePage',
          precarico: CheckExamUtils.precaricaBachecaAppelli,
        ),
      ),
      (r) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Il disegno e' pensato senza ingrandimento testi: bloccando la scala a 1
    // le proporzioni restano quelle del mockup su qualsiasi iPhone.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.0,
      child: _contenuto(context),
    );
  }

  Widget _contenuto(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final careers = _careers(auth);
    final currentKey = auth.selectedCareer == null
        ? null
        : AuthController.buildCareerSelectionKey(auth.selectedCareer!);

    // Se nessuna carriera risulta ancora selezionata (caso tipico subito dopo
    // il login) viene evidenziata la predefinita, altrimenti la prima attiva:
    // in questo modo l'alone azzurro attorno alla card si vede sempre.
    String? chiaveEvidenziata = currentKey;
    if (chiaveEvidenziata == null && careers.isNotEmpty) {
      final bool predefinitaPresente = _defaultKey != null &&
          careers.any(
              (c) => AuthController.buildCareerSelectionKey(c) == _defaultKey);
      if (predefinitaPresente) {
        chiaveEvidenziata = _defaultKey;
      } else {
        final attiva = careers.firstWhere(
          (c) => (c['staStuDes'] ?? '').toString().toLowerCase().contains(
                'attiv',
              ),
          orElse: () => careers.first,
        );
        chiaveEvidenziata = AuthController.buildCareerSelectionKey(attiva);
      }
    }

    return StudentFrame(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StudentHero(
              eyebrow: 'AREA STUDENTE',
              title: 'Seleziona la carriera',
              height: 168,
              back: !widget.selectionMode,
              bottomSpace: 24,
            ),
            // Margine laterale 28: le card risultano meno larghe e piu
            // proporzionate rispetto all'altezza, come nel disegno.
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 42),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (careers.isEmpty)
                    const StudentEmpty('Nessuna carriera disponibile')
                  else
                    for (final career in careers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _CardCarriera(
                          career: career,
                          evidenziata: chiaveEvidenziata ==
                              AuthController.buildCareerSelectionKey(career),
                          predefinita: _defaultKey ==
                              AuthController.buildCareerSelectionKey(career),
                          onApri: () => _open(career),
                          onPredefinita: (v) => _setDefault(career, v),
                        ),
                      ),
                  const SizedBox(height: 6),
                  const StudentNote(
                    'La carriera predefinita si apre automaticamente '
                    "all'accesso. Puoi cambiarla in qualsiasi momento dal menu.",
                  ),
                  const SizedBox(height: 26),
                  const StudentSectionTitle('Hai bisogno di aiuto?'),
                  StudentListCard(
                    children: [
                      StudentRow(
                        leading: _pastiglia(Icons.help_outline_rounded),
                        title: 'Segreteria studenti',
                        subtitle: 'Apri un ticket o prenota uno sportello',
                        trailing: Icon(Icons.arrow_forward_rounded,
                            size: 18, color: AppColors.primaryDarkColor),
                        onTap: () =>
                            Navigator.pushNamed(context, '/campusServices'),
                      ),
                      StudentRow(
                        leading:
                            _pastiglia(Icons.location_city_rounded, verde: true),
                        title: 'Servizi universitari',
                        subtitle: 'Sedi, contatti e orari di ateneo',
                        trailing: Icon(Icons.arrow_forward_rounded,
                            size: 18, color: AppColors.primaryDarkColor),
                        onTap: () =>
                            Navigator.pushNamed(context, '/campusServices'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Pastiglia quadrata con icona usata nelle voci di aiuto.
  Widget _pastiglia(IconData icona, {bool verde = false}) => Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: verde ? AppColors.greenPale : AppColors.primaryPaleColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icona,
            size: 19,
            color: verde ? AppColors.greenColor : AppColors.primaryColor),
      );
}

/// Card della singola carriera: parte alta con corso, matricola e stato,
/// striscia inferiore con l'interruttore "Carriera predefinita" (carriere
/// attive) oppure la dicitura "Sola consultazione" (carriere cessate).
class _CardCarriera extends StatelessWidget {
  final Map<String, dynamic> career;

  /// Carriera in uso / predefinita: riceve il bordo azzurro e l'alone.
  final bool evidenziata;
  final bool predefinita;
  final VoidCallback onApri;
  final ValueChanged<bool> onPredefinita;

  const _CardCarriera({
    required this.career,
    required this.evidenziata,
    required this.predefinita,
    required this.onApri,
    required this.onPredefinita,
  });

  @override
  Widget build(BuildContext context) {
    final String nome = (career['cdsDes'] ?? 'Corso di laurea').toString();
    final String matricola = (career['matricola'] ?? '\u2014').toString();
    final String stato = (career['staStuDes'] ?? '').toString();
    final bool attiva = stato.toLowerCase().contains('attiv');

    final dettaglio = career['dettaglioTratto'] as Map<String, dynamic>?;
    final String? anno = dettaglio?['annoCorso']?.toString();
    final String? aa = dettaglio?['aaIscrId']?.toString();
    final String? tipo = _tipoCorso(dettaglio?['tipoCorsoCod']?.toString());

    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: evidenziata
              ? AppColors.primaryColor.withValues(alpha: .45)
              : AppColors.lineColor,
          width: evidenziata ? 1.6 : 1,
        ),
        // Alone attorno alla card selezionata: un'ombra larga e diffusa piu
        // una piu vicina al bordo, cosi l'effetto si vede anche sul bianco.
        boxShadow: evidenziata
            ? [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: .22),
                  blurRadius: 30,
                  spreadRadius: -4,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: .15),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : studentShadowSm,
      ),
      // Contenuto rientrato e ritagliato a parte, cosi il bordo resta visibile
      // anche sui due angoli in basso.
      child: Padding(
        padding: EdgeInsets.all(evidenziata ? 1.6 : 1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(evidenziata ? 22.4 : 23),
          child: Column(
            children: [
          InkWell(
            onTap: onApri,
            child: Padding(
              padding: const EdgeInsets.all(19),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pastiglia con il tocco: azzurra per la carriera attiva,
                  // grigia per quella cessata.
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: attiva
                          ? AppColors.primaryPaleColor
                          : AppColors.lineColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.school_outlined,
                      size: 22,
                      color: attiva
                          ? AppColors.primaryColor
                          : AppColors.inkFaint,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nome,
                          style: displayStyle(
                            size: 17,
                            weight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Matricola $matricola${tipo == null ? '' : ' \u00b7 $tipo'}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        const SizedBox(height: 11),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            _targhetta(
                              attiva
                                  ? 'Attivo'
                                  : (stato.isEmpty ? 'Carriera' : stato),
                              verde: attiva,
                              corallo: !attiva,
                              icona: attiva ? Icons.check_rounded : null,
                            ),
                            if (attiva && anno != null && anno.isNotEmpty)
                              _targhetta(
                                  '$anno\u00b0 anno${aa == null ? '' : ' \u00b7 ${_annoAccademico(aa)}'}')
                            else if (!attiva && aa != null && aa.isNotEmpty)
                              _targhetta('Conclusa ${_annoFine(aa)}'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Striscia inferiore.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.canvasColor,
              border: Border(top: BorderSide(color: AppColors.lineColor)),
            ),
            child: attiva
                ? Row(
                    children: [
                      Icon(Icons.star_outline_rounded,
                          size: 18, color: AppColors.inkSoft),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Carriera predefinita',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                      StudentSwitch(
                          value: predefinita, onChanged: onPredefinita),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sola consultazione',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: onApri,
                        child: Row(
                          children: [
                            Text(
                              'Apri',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDarkColor,
                              ),
                            ),
                            SizedBox(width: 5),
                            Icon(Icons.arrow_forward_rounded,
                                size: 15, color: AppColors.primaryDarkColor),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
            ],
          ),
        ),
      ),
    );
  }

  /// Targhetta di stato: piu grande di quella standard perche' nel disegno
  /// riempie bene la larghezza della card.
  Widget _targhetta(String testo,
      {bool verde = false, bool corallo = false, IconData? icona}) {
    final Color sfondo = corallo
        ? kCoralPale
        : verde
            ? AppColors.greenPale
            : AppColors.primaryPaleColor;
    final Color colore = corallo
        ? AppColors.errorColor
        : verde
            ? AppColors.greenColor
            : AppColors.primaryColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: sfondo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icona != null) ...[
            Icon(icona, size: 12, color: colore),
            const SizedBox(width: 5),
          ],
          Text(
            testo,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: colore,
            ),
          ),
        ],
      ),
    );
  }

  /// "2025" diventa "2025/26" come nell'anno accademico.
  String _annoAccademico(String aa) {
    final int? inizio = int.tryParse(aa);
    if (inizio == null) return aa;
    final String fine = ((inizio + 1) % 100).toString().padLeft(2, '0');
    return '$inizio/$fine';
  }

  /// Anno di chiusura mostrato sulle carriere cessate.
  String _annoFine(String aa) {
    final int? inizio = int.tryParse(aa);
    return inizio == null ? aa : (inizio + 1).toString();
  }

  /// Etichetta leggibile del tipo di corso restituito dalle API.
  String? _tipoCorso(String? cod) {
    switch (cod) {
      case 'L':
        return 'Triennale';
      case 'LM':
        return 'Magistrale';
      case 'LM5':
      case 'LM6':
        return 'Magistrale a ciclo unico';
      case 'D1':
      case 'D2':
        return 'Dottorato';
      default:
        return null;
    }
  }
}
