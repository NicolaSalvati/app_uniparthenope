import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/taxes_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/taxes_provider.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Schermata "Tasse e contributi" fedele al mockup: dock con anello verde e
/// totale versato, segmented Da pagare / Pagate, card grandi con bordo sinistro
/// colorato, importo serif, chip informativi, codice IUR e agevolazioni.
class FeesUniStudentPage extends StatefulWidget {
  const FeesUniStudentPage({super.key});

  @override
  State<FeesUniStudentPage> createState() => _FeesUniStudentPageState();
}

class _FeesUniStudentPageState extends State<FeesUniStudentPage> {
  int _tab = 1; // 0 = da pagare, 1 = pagate

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().authenticatedUser?.user;
      if (user != null) StudentUtils.taxesStudent(context, user);
    });
  }

  /// L'API restituisce l'importo già formattato (es. "16,00 €", con
  /// simbolo euro e spazio non separabile) invece di un numero puro: senza
  /// ripulirlo prima, double.tryParse falliva sempre e l'importo appariva 0.
  /// Anno accademico (inizio) da una data dd/MM/yyyy, null se non
  /// interpretabile (es. "null" letterale restituito dall'API).
  int? _annoAccademicoChiave(String raw) {
    final parti = raw.trim().split('/');
    if (parti.length != 3) return null;
    final mese = int.tryParse(parti[1]);
    final anno = int.tryParse(parti[2]);
    if (mese == null || anno == null) return null;
    return mese >= 9 ? anno : anno - 1;
  }

  String _annoAccademicoEtichetta(int inizio) =>
      '$inizio/${((inizio + 1) % 100).toString().padLeft(2, '0')}';

  /// Raggruppa le card per anno accademico (più recente prima), con un
  /// gruppo "Senza data" in fondo per le voci non databili — invece di un
  /// unico elenco indistinto.
  List<Widget> _sezioniPerAnno<T>(
    List<T> voci,
    String Function(T) dataGrezza,
    Widget Function(T) card,
  ) {
    final gruppi = <int?, List<T>>{};
    for (final v in voci) {
      final chiave = _annoAccademicoChiave(dataGrezza(v));
      gruppi.putIfAbsent(chiave, () => []).add(v);
    }
    final anni = gruppi.keys.where((k) => k != null).toList()
      ..sort((a, b) => b!.compareTo(a!));
    final ordinati = [...anni, if (gruppi.containsKey(null)) null];

    final widgets = <Widget>[];
    for (final anno in ordinati) {
      final voci = gruppi[anno]!;
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 10),
        child: Row(
          children: [
            Text(
              anno == null
                  ? AppLocalizations.of(context).translate('no_date_label')
                  : _annoAccademicoEtichetta(anno),
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
                color: AppColors.inkFaint,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
                child: Divider(
                    height: 1, thickness: 1, color: AppColors.lineColor)),
          ],
        ),
      ));
      widgets.addAll(voci.map(card));
    }
    return widgets;
  }

  double _importo(String raw) {
    final pulito = raw.replaceAll(RegExp(r'[^0-9.,\-]'), '');
    return double.tryParse(pulito.replaceAll('.', '').replaceAll(',', '.')) ??
        0;
  }

  String _euro(double valore) {
    final fixed = valore.toStringAsFixed(2);
    final parti = fixed.split('.');
    final cifre = parti.first.split('').reversed.toList();
    final gruppi = <String>[];
    for (var i = 0; i < cifre.length; i++) {
      if (i > 0 && i % 3 == 0) gruppi.add('.');
      gruppi.add(cifre[i]);
    }
    return '${gruppi.reversed.join()},${parti[1]}';
  }

  /// Estrae il numero di rata dalla descrizione, quando presente.
  String? _rata(String desc) {
    final match = RegExp(r'(\d+)[\^\u00b0a]?\s*rata', caseSensitive: false)
        .firstMatch(desc);
    if (match != null) {
      return '${match.group(1)}\u00aa ${AppLocalizations.of(context).translate('installment_suffix')}';
    }
    if (desc.toLowerCase().contains('unica')) {
      return AppLocalizations.of(context).translate('single_installment_label');
    }
    return null;
  }

  void _messaggio(String testo) {
    showStudentToast(context, testo, icon: Icons.info_outline_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final taxes = context.watch<TaxesDataProvider>().allTaxesInfo;
    final career = context.watch<AuthProvider>().selectedCareer;
    final dettaglio = career?['dettaglioTratto'];

    // L'API delle tasse e' scoped per persona (persId), non per carriera:
    // uno studente con piu' carriere/immatricolazioni vede in un colpo solo
    // anche i pagamenti di carriere precedenti (es. voci del 2019 su una
    // carriera avviata nel 2025). L'API non manda un id-carriera per singola
    // voce, quindi l'unico filtro possibile lato app e' l'anno di inizio
    // della carriera selezionata, ricavato da aaIscrId (anno di iscrizione
    // del tratto corrente) e annoCorso (anno di corso corrente): es.
    // aaIscrId 2025 e annoCorso 1 => la carriera e' iniziata nel 2025.
    int? annoInizioCarriera;
    if (dettaglio is Map) {
      final aaIscr = int.tryParse((dettaglio['aaIscrId'] ?? '').toString());
      final annoCorso = int.tryParse((dettaglio['annoCorso'] ?? '').toString());
      if (aaIscr != null) {
        annoInizioCarriera = (annoCorso != null && annoCorso > 0)
            ? aaIscr - (annoCorso - 1)
            : aaIscr;
      }
    }
    bool diQuestaCarriera(String dataGrezza) {
      if (annoInizioCarriera == null) return true;
      final anno = _annoAccademicoChiave(dataGrezza);
      return anno == null || anno >= annoInizioCarriera;
    }

    final pagate = (taxes?.payed ?? <Payed>[])
        .where((p) => diQuestaCarriera(p.dataPagamento))
        .toList();
    final daPagare = (taxes?.toPay ?? <ToPay>[])
        .where((d) => diQuestaCarriera(d.scadFattura))
        .toList();

    final now = DateTime.now();
    final inizio = now.month >= 9 ? now.year : now.year - 1;
    final aa = '$inizio/${((inizio + 1) % 100).toString().padLeft(2, '0')}';

    // Fix: il totale in intestazione diceva "TOTALE VERSATO $aa" ma sommava
    // TUTTI i pagamenti mai fatti, anche di anni passati (es. 2019) — il
    // conto non corrispondeva all'anno scritto. Ora somma solo l'anno
    // accademico corrente, come dichiara l'etichetta.
    final pagateAnno =
        pagate.where((p) => _annoAccademicoChiave(p.dataPagamento) == inizio);
    var totalePagato = 0.0;
    for (final p in pagateAnno) {
      totalePagato += _importo(p.importo);
    }
    final daPagareAnno =
        daPagare.where((d) => _annoAccademicoChiave(d.scadFattura) == inizio);
    var totaleDaPagareAnno = 0.0;
    for (final d in daPagareAnno) {
      totaleDaPagareAnno += _importo(d.importo);
    }
    final totaleAnno = totalePagato + totaleDaPagareAnno;
    final pct = totaleAnno > 0
        ? (totalePagato / totaleAnno).clamp(0.0, 1.0).toDouble()
        : (daPagare.isEmpty ? 1.0 : 0.0);

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      // Header fisso, come Home e Libretto: solo il resto scorre sotto,
      // altrimenti l'header sparisce scrollando e il contenuto ci finisce
      // sopra.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: AppLocalizations.of(context).translate('payments_eyebrow'),
            title: AppLocalizations.of(context).translate('menu_fees'),
            bottomSpace: 40,
            // La freccia torna alla home (sezione raggiunta direttamente,
            // non sottopagina di un'altra sezione).
            // Stesso blu piatto della home, non il gradiente di default.
            background: kStudentBlue,
          ),
          // Fisso insieme all'header, come il dock della Home/Libretto.
          StudentDock(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StudentRing(
                      percent: pct,
                      value: '${(pct * 100).round()}%',
                      label: AppLocalizations.of(context).translate('paid_ring_label'),
                      color: AppColors.greenColor,
                      size: 92,
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppLocalizations.of(context).translate('total_paid_label')} $aa',
                            style: TextStyle(
                              fontSize: 9.5,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                              color: AppColors.inkFaint,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_euro(totalePagato)} \u20ac',
                            style: displayStyle(
                              size: 27,
                              weight: FontWeight.w700,
                              color: AppColors.primaryDarkColor,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${pagateAnno.length} ${pagateAnno.length == 1 ? AppLocalizations.of(context).translate('payment_singular_label') : AppLocalizations.of(context).translate('payment_plural_label')} \u00b7 ${daPagareAnno.length} ${AppLocalizations.of(context).translate('due_soon_suffix')}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color:
                          daPagare.isEmpty ? AppColors.greenPale : kCoralPale,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          daPagare.isEmpty
                              ? Icons.check_circle_rounded
                              : Icons.schedule_rounded,
                          size: 14,
                          color: daPagare.isEmpty
                              ? kLodeGreen
                              : AppColors.errorColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          daPagare.isEmpty
                              ? AppLocalizations.of(context)
                                  .translate('payment_position_regular')
                              : '${AppLocalizations.of(context).translate('pending_payments_prefix')} ${daPagare.length} ${AppLocalizations.of(context).translate('pending_payments_suffix')}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: daPagare.isEmpty
                                ? kLodeGreen
                                : AppColors.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Segmented "Da pagare / Pagate" fisso insieme al dock: solo
          // l'elenco sotto scorre.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: StudentSegmented(
              items: [
                '${AppLocalizations.of(context).translate('fees_pending_count')} \u00b7 ${daPagare.length}',
                '${AppLocalizations.of(context).translate('fees_paid_count')} \u00b7 ${pagate.length}',
              ],
              selected: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 140),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (taxes == null)
                          const SizedBox(height: 260, child: StudentLoading())
                        else if (_tab == 0)
                          daPagare.isEmpty
                              ? StudentEmpty(AppLocalizations.of(context)
                                  .translate('no_pending_payments_message'))
                              : Column(
                                  children: _sezioniPerAnno(
                                    daPagare,
                                    (t) => t.scadFattura,
                                    _cardDaPagare,
                                  ),
                                )
                        else
                          pagate.isEmpty
                              ? StudentEmpty(AppLocalizations.of(context)
                                  .translate('empty_completed_fees'))
                              : Column(
                                  children: _sezioniPerAnno(
                                    pagate,
                                    (p) => p.dataPagamento,
                                    _cardPagata,
                                  ),
                                ),

                        const SizedBox(height: 6),
                        StudentNote(
                          AppLocalizations.of(context)
                              .translate('download_receipts_note'),
                          bold: AppLocalizations.of(context)
                              .translate('download_receipts_bold'),
                          icon: Icons.download_rounded,
                        ),

                        // -------------------- agevolazioni --------------------
                        const SizedBox(height: 26),
                        StudentSectionTitle(AppLocalizations.of(context)
                            .translate('benefits_section_title')),
                        StudentListCard(
                          children: [
                            StudentRow(
                              onTap: () => _messaggio(AppLocalizations.of(
                                      context)
                                  .translate('isee_check_message')),
                              leading: _icona(Icons.description_outlined),
                              title: AppLocalizations.of(context)
                                  .translate('isee_title'),
                              subtitle: AppLocalizations.of(context)
                                  .translate('isee_subtitle'),
                              trailing: StudentPill(
                                  AppLocalizations.of(context)
                                      .translate('valid_label'),
                                  green: true, icon: Icons.check_rounded),
                            ),
                            StudentRow(
                              onTap: () => _messaggio(AppLocalizations.of(
                                      context)
                                  .translate('scholarship_message')),
                              leading: _icona(Icons.school_outlined),
                              title: AppLocalizations.of(context)
                                  .translate('scholarship_title'),
                              subtitle: AppLocalizations.of(context)
                                  .translate('scholarship_subtitle'),
                              trailing: Icon(Icons.chevron_right_rounded,
                                  size: 20, color: AppColors.inkFaint),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _icona(IconData icona) => Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primaryPaleColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icona, size: 19, color: AppColors.primaryDarkColor),
      );

  /// Card di una tassa gia' pagata: bordo sinistro verde e check.
  Widget _cardPagata(Payed p) {
    final chips = <String>[
      if (p.dataPagamento.trim().isNotEmpty)
        '${AppLocalizations.of(context).translate('paid_on_prefix')} ${p.dataPagamento.split(' ').first}',
      if (_rata(p.desc) != null) _rata(p.desc)!,
      if (p.nBollettino != null && p.nBollettino!.trim().isNotEmpty)
        '${AppLocalizations.of(context).translate('notice_prefix')} ${p.nBollettino}',
    ];

    return _guscio(
      colore: AppColors.greenColor,
      icona: Icons.check_rounded,
      sfondoIcona: AppColors.greenPale,
      coloreIcona: kLodeGreen,
      titolo: p.desc,
      importo: '${_euro(_importo(p.importo))} \u20ac',
      coloreImporto: AppColors.greenColor,
      chips: chips,
      codice:
          (p.iur != null && p.iur!.trim().isNotEmpty) ? 'IUR ${p.iur}' : null,
      sfondoCodice: AppColors.greenPale,
      coloreCodice: kLodeGreen,
    );
  }

  /// Card di una tassa da pagare: bordo sinistro corallo e importo evidenziato.
  Widget _cardDaPagare(ToPay t) {
    final chips = <String>[
      if (t.scadFattura.trim().isNotEmpty)
        'Scade il ${t.scadFattura.split(' ').first}',
      if (_rata(t.desc) != null) _rata(t.desc)!,
    ];

    return _guscio(
      colore: AppColors.errorColor,
      icona: Icons.priority_high_rounded,
      sfondoIcona: kCoralPale,
      coloreIcona: AppColors.errorColor,
      titolo: t.desc,
      importo: '${_euro(_importo(t.importo))} \u20ac',
      coloreImporto: AppColors.errorColor,
      chips: chips,
      codice: t.iuv.trim().isEmpty ? null : 'IUV ${t.iuv}',
      sfondoCodice: kCoralPale,
      coloreCodice: AppColors.errorColor,
      azione: 'Paga con pagoPA',
      onAzione: () => _messaggio('Pagamento disponibile su Esse3 / pagoPA'),
    );
  }

  /// Guscio comune delle fee card.
  Widget _guscio({
    required Color colore,
    required IconData icona,
    required Color sfondoIcona,
    required Color coloreIcona,
    required String titolo,
    required String importo,
    required Color coloreImporto,
    required List<String> chips,
    String? codice,
    Color? sfondoCodice,
    Color? coloreCodice,
    String? azione,
    VoidCallback? onAzione,
  }) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.lineColor),
          boxShadow: studentShadowSm,
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: colore),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sfondoIcona,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icona, size: 16, color: coloreIcona),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              titolo,
                              style: displayStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: AppColors.primaryDarkColor,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            importo,
                            style: displayStyle(
                              size: 18,
                              weight: FontWeight.w700,
                              color: coloreImporto,
                            ),
                          ),
                        ],
                      ),
                      if (chips.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: chips
                              .map((c) => Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 11, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryPaleColor,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      c,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryColor,
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],
                      if (codice != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: sfondoCodice ?? AppColors.primaryPaleColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            codice,
                            style: TextStyle(
                              fontSize: 10.5,
                              letterSpacing: .4,
                              fontWeight: FontWeight.w700,
                              color: coloreCodice ?? AppColors.primaryColor,
                            ),
                          ),
                        ),
                      ],
                      if (azione != null) ...[
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: onAzione,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryDarkColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: Text(
                              azione,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
