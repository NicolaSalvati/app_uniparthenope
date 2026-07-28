import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../provider/auth_provider.dart';
import '../../widget/custom_loading_indicator.dart';

/// Colori della schermata Libretto.
/// Stessa palette del menu Appelli: blu #0A4787 come colore principale,
/// bianco protagonista, verde riservato esclusivamente alla lode.
class PaletteLibretto {
  static const Color blu = Color(0xFF0A4787);
  static const Color bluScuro = Color(0xFF073665);
  static const Color bluTenue = Color(0xFFE3ECF6);
  static const Color bluTenue2 = Color(0xFFD6E3F1);
  static const Color testo = Color(0xFF101828);
  static const Color secondario = Color(0xFF667085);
  static const Color attenuato = Color(0xFF98A2B3);
  static const Color linea = Color(0xFFE1E7ED);
  static const Color superficie = Color(0xFFEEF2F7);
  static const Color verde = Color(0xFF158A50);
}

class StudentCarrerPage extends StatefulWidget {
  const StudentCarrerPage({super.key});

  @override
  State<StudentCarrerPage> createState() => _StudentCarrerPageState();
}

class _StudentCarrerPageState extends State<StudentCarrerPage> {
  static const double _spazioFondoLista = 20;

  static const List<String> _mesiBrevi = [
    'gen',
    'feb',
    'mar',
    'apr',
    'mag',
    'giu',
    'lug',
    'ago',
    'set',
    'ott',
    'nov',
    'dic',
  ];

  @override
  Widget build(BuildContext context) {
    final totalExamStats =
        Provider.of<ExamDataProvider>(context).totalExamStudent;
    final aritmeticAverageStats =
        Provider.of<ExamDataProvider>(context).aritmeticAverageStatsStudent;
    final weightedAverageStats =
        Provider.of<ExamDataProvider>(context).weightedAverageStatsStudent;
    final allExamInfo = Provider.of<ExamDataProvider>(context).allExamStudent;
    final averageLoadWarningKey =
        Provider.of<ExamDataProvider>(context).averageLoadWarningKey;

    final careerState = checkCareerState(
      totalExamStats: totalExamStats,
      aritmeticAverageStats: aritmeticAverageStats,
      weightedAverageStats: weightedAverageStats,
      allExamInfo: allExamInfo,
    );

    final resolvedTotalExamStats =
        _resolveTotalExamStats(totalExamStats, allExamInfo);

    Widget contenuto;
    switch (careerState) {
      case CareerState.loading:
        contenuto = Center(
          child: CustomLoadingIndicator(
            text: AppLocalizations.of(context).translate('loading_career'),
            slowText:
                AppLocalizations.of(context).translate('loading_career_slow'),
            myColor: PaletteLibretto.blu,
          ),
        );
        break;
      case CareerState.empty:
        contenuto = _statoVuoto(context);
        break;
      case CareerState.populated:
        contenuto = _listaEsami(
          context,
          esami: allExamInfo!,
          statistiche: resolvedTotalExamStats,
          avvisoMedia: averageLoadWarningKey,
        );
        break;
    }

    return Scaffold(
      backgroundColor: PaletteLibretto.superficie,
      extendBody: true,
      body: Column(
        children: [
          _intestazione(
            context,
            weightedAverageStats: weightedAverageStats,
            statistiche:
                careerState == CareerState.populated ? resolvedTotalExamStats : null,
          ),
          Expanded(child: contenuto),
        ],
      ),
      bottomNavigationBar: const BottomNavBarComponent(),
    );
  }

  // ---------------------------------------------------------------------
  // Header fisso: eyebrow, titolo e striscia statistiche
  // ---------------------------------------------------------------------

  Widget _intestazione(
    BuildContext context, {
    required dynamic weightedAverageStats,
    required dynamic statistiche,
  }) {
    final selectedCareer =
        Provider.of<AuthProvider>(context, listen: false).selectedCareer;
    final corso = selectedCareer?['cdsDes']?.toString();
    final annoCorso =
        selectedCareer?['dettaglioTratto']?['annoCorso']?.toString();
    final eyebrow = _componiEyebrow(corso, annoCorso);

    final mediaTrenta = weightedAverageStats != null
        ? (weightedAverageStats.trenta as num).toStringAsFixed(1)
        : '--';
    final baseTrenta = weightedAverageStats != null
        ? weightedAverageStats.baseTrenta.toString()
        : '30';
    final mediaCento = weightedAverageStats != null
        ? (weightedAverageStats.centodieci as num).toStringAsFixed(1)
        : '--';
    final baseCento = weightedAverageStats != null
        ? weightedAverageStats.baseCentodieci.toString()
        : '110';
    final cfuPar = statistiche != null
        ? '${(statistiche.cfuPar as num).toInt()}'
        : '--';
    final cfuTot = statistiche != null
        ? '${(statistiche.cfuTot as num).toInt()}'
        : '--';
    final esamiDati =
        statistiche != null ? '${statistiche.numAdSuperate}' : '--';
    final esamiTotali =
        statistiche != null ? '${statistiche.totAdSuperate}' : '--';

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PaletteLibretto.blu, PaletteLibretto.bluScuro],
        ),
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 14,
        left: 18,
        right: 18,
        bottom: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Libretto',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _cellaStatistica(mediaTrenta, '/$baseTrenta', 'MEDIA'),
                  _separatoreVerticale(),
                  _cellaStatistica(mediaCento, '/$baseCento', 'MEDIA 110'),
                  _separatoreVerticale(),
                  _cellaStatistica(cfuPar, '/$cfuTot', 'CFU'),
                  _separatoreVerticale(),
                  _cellaStatistica(esamiDati, '/$esamiTotali', 'ESAMI DATI'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _separatoreVerticale() {
    return Container(
      width: 1,
      color: Colors.white.withValues(alpha: 0.16),
    );
  }

  Widget _cellaStatistica(String valore, String base, String etichetta) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text.rich(
            TextSpan(
              text: valore,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
              children: [
                TextSpan(
                  text: base,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            etichetta,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  String _componiEyebrow(String? corso, String? annoCorso) {
    final nomeCorso =
        (corso == null || corso.trim().isEmpty) ? 'AREA STUDENTE' : corso.trim().toUpperCase();
    final romano = _annoRomano(annoCorso);
    if (romano == null) return nomeCorso;
    return '$nomeCorso \u00b7 $romano ANNO';
  }

  String? _annoRomano(String? annoCorso) {
    switch (annoCorso) {
      case '1':
        return 'I';
      case '2':
        return 'II';
      case '3':
        return 'III';
      case '4':
        return 'IV';
      case '5':
        return 'V';
      case '6':
        return 'VI';
      default:
        return null;
    }
  }

  // ---------------------------------------------------------------------
  // Stato vuoto
  // ---------------------------------------------------------------------

  Widget _statoVuoto(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: PaletteLibretto.linea),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: PaletteLibretto.bluTenue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.school_outlined,
                color: PaletteLibretto.blu,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              AppLocalizations.of(context).translate('empty_exam'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: PaletteLibretto.testo,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Lista esami: unica area scrollabile, raggruppata per anno di corso
  // dal primo anno fino all'ultimo
  // ---------------------------------------------------------------------

  Widget _listaEsami(
    BuildContext context, {
    required List<ExamData> esami,
    required dynamic statistiche,
    required String? avvisoMedia,
  }) {
    final gruppi = _raggruppaPerAnno(esami);
    final anni = gruppi.keys.toList()..sort();

    final elementi = <Widget>[];

    if (avvisoMedia != null) {
      elementi.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: _CareerWarningBanner(
            message: AppLocalizations.of(context).translate(avvisoMedia),
          ),
        ),
      );
    }

    for (final anno in anni) {
      elementi.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
          child: Text(
            _etichettaAnno(anno),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: PaletteLibretto.bluScuro,
            ),
          ),
        ),
      );
      elementi.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _cardAnno(gruppi[anno]!),
        ),
      );
    }

    // Due piccole card statistiche, separate, in fondo a tutto l'elenco.
    elementi.add(
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: Row(
          children: [
            Expanded(
              child: _SchedaStatistica(
                icona: Icons.show_chart_rounded,
                etichetta: 'Andamento voti',
                sottotitolo: 'Grafico esami',
                onTap: () => _apriFoglioVoti(context, esami),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SchedaStatistica(
                icona: Icons.bar_chart_rounded,
                etichetta: 'Riepilogo CFU',
                sottotitolo: 'Per anno',
                onTap: () => _apriFoglioCfu(context, esami, statistiche),
              ),
            ),
          ],
        ),
      ),
    );

    return ListView(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: kBottomNavigationBarHeight +
            MediaQuery.viewPaddingOf(context).bottom +
            _spazioFondoLista,
      ),
      children: elementi,
    );
  }

  Map<int, List<ExamData>> _raggruppaPerAnno(List<ExamData> esami) {
    final gruppi = <int, List<ExamData>>{};
    for (final esame in esami) {
      final anno = esame.annoId ?? 1;
      gruppi.putIfAbsent(anno, () => []).add(esame);
    }
    for (final lista in gruppi.values) {
      lista.sort((a, b) {
        final aSuperato = a.status.esito == 'S';
        final bSuperato = b.status.esito == 'S';
        // Gli esami ancora da sostenere vanno in coda al gruppo.
        if (aSuperato != bSuperato) return aSuperato ? -1 : 1;
        return _dataEsame(a).compareTo(_dataEsame(b));
      });
    }
    return gruppi;
  }

  String _etichettaAnno(int anno) {
    switch (anno) {
      case 1:
        return 'Primo anno';
      case 2:
        return 'Secondo anno';
      case 3:
        return 'Terzo anno';
      case 4:
        return 'Quarto anno';
      case 5:
        return 'Quinto anno';
      case 6:
        return 'Sesto anno';
      default:
        return 'Anno $anno';
    }
  }

  Widget _cardAnno(List<ExamData> esami) {
    final righe = <Widget>[];
    for (var i = 0; i < esami.length; i++) {
      righe.add(_rigaEsame(esami[i]));
      if (i < esami.length - 1) {
        righe.add(
          const Divider(
            height: 1,
            thickness: 1,
            color: PaletteLibretto.superficie,
          ),
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PaletteLibretto.linea),
        boxShadow: [
          BoxShadow(
            color: PaletteLibretto.testo.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: Column(children: righe),
    );
  }

  Widget _rigaEsame(ExamData esame) {
    final superato = esame.status.esito == 'S';
    final conLode = superato && esame.status.lode == 1;
    final voto = !superato
        ? '\u2014'
        : conLode
            ? '30L'
            : esame.status.voto != null
                ? esame.status.voto!.toInt().toString()
                : 'OK';
    final dataBreve = _dataBreve(esame.status.data);
    final cfu = esame.cfu != null ? '${esame.cfu!.toInt()} CFU' : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: conLode ? PaletteLibretto.verde : PaletteLibretto.bluTenue2,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Text(
                voto,
                style: TextStyle(
                  color: conLode ? Colors.white : PaletteLibretto.bluScuro,
                  fontSize: voto == '\u2014' ? 10 : 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  esame.nome ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: PaletteLibretto.testo,
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    children: [
                      if (dataBreve != null) ...[
                        TextSpan(text: dataBreve),
                        const TextSpan(
                          text: '  \u00b7  ',
                          style: TextStyle(color: PaletteLibretto.linea),
                        ),
                      ],
                      if (cfu != null) ...[
                        TextSpan(text: cfu),
                        const TextSpan(
                          text: '  \u00b7  ',
                          style: TextStyle(color: PaletteLibretto.linea),
                        ),
                      ],
                      TextSpan(
                        text: !superato
                            ? 'In corso'
                            : conLode
                                ? 'Con lode'
                                : 'Superato',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: !superato
                              ? PaletteLibretto.blu
                              : conLode
                                  ? PaletteLibretto.verde
                                  : PaletteLibretto.secondario,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: PaletteLibretto.attenuato,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Date
  // ---------------------------------------------------------------------

  DateTime _dataEsame(ExamData esame) {
    final grezza = esame.status.data;
    if (grezza == null || grezza.isEmpty) return DateTime(1900);
    final parte = grezza.split(' ')[0];
    final pezzi = parte.split('/');
    if (pezzi.length != 3) return DateTime(1900);
    final giorno = int.tryParse(pezzi[0]);
    final mese = int.tryParse(pezzi[1]);
    final anno = int.tryParse(pezzi[2]);
    if (giorno == null || mese == null || anno == null) return DateTime(1900);
    return DateTime(anno, mese, giorno);
  }

  String? _dataBreve(String? grezza) {
    if (grezza == null || grezza.isEmpty) return null;
    final parte = grezza.split(' ')[0];
    final pezzi = parte.split('/');
    if (pezzi.length != 3) return parte;
    final giorno = int.tryParse(pezzi[0]);
    final mese = int.tryParse(pezzi[1]);
    final anno = int.tryParse(pezzi[2]);
    if (giorno == null || mese == null || anno == null || mese < 1 || mese > 12) {
      return parte;
    }
    return '$giorno ${_mesiBrevi[mese - 1]} $anno';
  }

  // ---------------------------------------------------------------------
  // Foglio a comparsa: andamento voti
  // ---------------------------------------------------------------------

  void _apriFoglioVoti(BuildContext context, List<ExamData> esami) {
    final superati = esami
        .where((e) => e.status.esito == 'S' && e.status.voto != null)
        .toList()
      ..sort((a, b) => _dataEsame(a).compareTo(_dataEsame(b)));
    if (superati.isEmpty) return;

    final recenti = superati.length > 8
        ? superati.sublist(superati.length - 8)
        : superati;
    final voti = recenti.map((e) => e.status.voto!.toDouble()).toList();
    final lodi = recenti.map((e) => e.status.lode == 1).toList();

    final tuttiVoti = superati.map((e) => e.status.voto!.toDouble()).toList();
    final media = tuttiVoti.reduce((a, b) => a + b) / tuttiVoti.length;
    final massimo = tuttiVoti.reduce((a, b) => a > b ? a : b);
    final minimo = tuttiVoti.reduce((a, b) => a < b ? a : b);

    _mostraFoglio(
      context,
      titolo: 'Andamento voti',
      sottotitolo: 'Ultimi ${recenti.length} esami sostenuti',
      contenuto: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              painter: _GraficoVotiPainter(voti: voti, lodi: lodi),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: PaletteLibretto.superficie),
              ),
            ),
            child: Row(
              children: [
                _valoreRiassunto(media.toStringAsFixed(1), 'Media'),
                _valoreRiassunto(
                  massimo.toInt().toString(),
                  'Voto pi\u00f9 alto',
                  colore: PaletteLibretto.verde,
                ),
                _valoreRiassunto(minimo.toInt().toString(), 'Voto pi\u00f9 basso'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _valoreRiassunto(String valore, String etichetta, {Color? colore}) {
    return Expanded(
      child: Column(
        children: [
          Text(
            valore,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colore ?? PaletteLibretto.testo,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            etichetta,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: PaletteLibretto.attenuato,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Foglio a comparsa: riepilogo CFU
  // ---------------------------------------------------------------------

  void _apriFoglioCfu(
    BuildContext context,
    List<ExamData> esami,
    dynamic statistiche,
  ) {
    final cfuPerAnno = <int, double>{};
    for (final esame in esami) {
      if (esame.status.esito != 'S') continue;
      final anno = esame.annoId ?? 1;
      cfuPerAnno[anno] = (cfuPerAnno[anno] ?? 0) + (esame.cfu ?? 0);
    }
    if (cfuPerAnno.isEmpty && statistiche == null) return;

    final anni = cfuPerAnno.keys.toList()..sort();
    final massimo = cfuPerAnno.values.isEmpty
        ? 1.0
        : cfuPerAnno.values.reduce((a, b) => a > b ? a : b);

    final cfuPar = statistiche != null ? (statistiche.cfuPar as num).toDouble() : 0.0;
    final cfuTot = statistiche != null ? (statistiche.cfuTot as num).toDouble() : 0.0;

    _mostraFoglio(
      context,
      titolo: 'Riepilogo CFU',
      sottotitolo: 'Distribuzione per anno',
      contenuto: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final anno in anni) ...[
            _rigaBarra(
              nome: _etichettaAnno(anno),
              valore: '${cfuPerAnno[anno]!.toInt()} CFU',
              frazione: massimo > 0 ? cfuPerAnno[anno]! / massimo : 0,
            ),
            const SizedBox(height: 14),
          ],
          if (cfuTot > 0)
            Container(
              padding: const EdgeInsets.only(top: 14),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: PaletteLibretto.superficie),
                ),
              ),
              child: _rigaBarra(
                nome: 'Totale percorso',
                valore: '${cfuPar.toInt()}/${cfuTot.toInt()} CFU',
                frazione: cfuPar / cfuTot,
                colore: PaletteLibretto.verde,
              ),
            ),
        ],
      ),
    );
  }

  Widget _rigaBarra({
    required String nome,
    required String valore,
    required double frazione,
    Color colore = PaletteLibretto.blu,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              nome,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: PaletteLibretto.testo,
              ),
            ),
            Text(
              valore,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: PaletteLibretto.bluScuro,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: Container(
            height: 9,
            width: double.infinity,
            color: PaletteLibretto.superficie,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: frazione.clamp(0.0, 1.0),
              child: Container(color: colore),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Contenitore comune dei fogli a comparsa
  // ---------------------------------------------------------------------

  void _mostraFoglio(
    BuildContext context, {
    required String titolo,
    required String sottotitolo,
    required Widget contenuto,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (contestoFoglio) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: PaletteLibretto.linea,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titolo,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: PaletteLibretto.testo,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sottotitolo,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: PaletteLibretto.attenuato,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(contestoFoglio).pop(),
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: PaletteLibretto.superficie,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: PaletteLibretto.secondario,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                contenuto,
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Statistiche riassuntive quando l'endpoint dedicato non risponde
  // ---------------------------------------------------------------------

  dynamic _resolveTotalExamStats(
    dynamic totalExamStats,
    List<dynamic>? allExamInfo,
  ) {
    if (totalExamStats != null) return totalExamStats;

    final exams = allExamInfo ?? const [];
    final passedExams =
        exams.where((exam) => exam.status.esito == 'S').toList(growable: false);
    final completedCfu = passedExams.fold<double>(
      0,
      (sum, exam) => sum + ((exam.cfu as num?)?.toDouble() ?? 0),
    );
    final totalCfu = exams.fold<double>(
      0,
      (sum, exam) => sum + ((exam.cfu as num?)?.toDouble() ?? 0),
    );

    return _CareerSummaryData(
      totAdSuperate: exams.length,
      numAdSuperate: passedExams.length,
      cfuPar: completedCfu,
      cfuTot: totalCfu,
    );
  }
}

enum CareerState { loading, empty, populated }

CareerState checkCareerState({
  required dynamic totalExamStats,
  required dynamic aritmeticAverageStats,
  required dynamic weightedAverageStats,
  required dynamic allExamInfo,
}) {
  if (allExamInfo == null) {
    return CareerState.loading;
  }

  if (allExamInfo.isEmpty) {
    return CareerState.empty;
  }

  return CareerState.populated;
}

class _CareerSummaryData {
  final int totAdSuperate;
  final int numAdSuperate;
  final double cfuPar;
  final double cfuTot;

  const _CareerSummaryData({
    required this.totAdSuperate,
    required this.numAdSuperate,
    required this.cfuPar,
    required this.cfuTot,
  });
}

class _CareerWarningBanner extends StatelessWidget {
  final String message;

  const _CareerWarningBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3C46D)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            color: Color(0xFF9A6700),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF7A5100),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Piccola card-bottone per aprire i fogli statistiche.
class _SchedaStatistica extends StatelessWidget {
  final IconData icona;
  final String etichetta;
  final String sottotitolo;
  final VoidCallback onTap;

  const _SchedaStatistica({
    required this.icona,
    required this.etichetta,
    required this.sottotitolo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: PaletteLibretto.linea),
            boxShadow: [
              BoxShadow(
                color: PaletteLibretto.testo.withValues(alpha: 0.04),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: PaletteLibretto.bluTenue2,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icona,
                  size: 16,
                  color: PaletteLibretto.bluScuro,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      etichetta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: PaletteLibretto.testo,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      sottotitolo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: PaletteLibretto.attenuato,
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
}

/// Grafico a linea leggero (nessuna libreria esterna): voti in ordine
/// cronologico, punti verdi per la lode, blu per gli altri.
class _GraficoVotiPainter extends CustomPainter {
  final List<double> voti;
  final List<bool> lodi;

  static const double _votoMinimo = 18;
  static const double _votoMassimo = 30;

  _GraficoVotiPainter({required this.voti, required this.lodi});

  @override
  void paint(Canvas canvas, Size size) {
    const margineSinistro = 24.0;
    const margineDestro = 10.0;
    const margineAlto = 8.0;
    const margineBasso = 12.0;
    final larghezza = size.width - margineSinistro - margineDestro;
    final altezza = size.height - margineAlto - margineBasso;

    double ascissa(int indice) {
      if (voti.length == 1) return margineSinistro + larghezza / 2;
      return margineSinistro + larghezza * indice / (voti.length - 1);
    }

    double ordinata(double voto) {
      final frazione =
          (voto - _votoMinimo) / (_votoMassimo - _votoMinimo);
      return margineAlto + altezza * (1 - frazione.clamp(0.0, 1.0));
    }

    // Griglia orizzontale con etichette 30 / 24 / 18.
    final pennaGriglia = Paint()
      ..color = PaletteLibretto.superficie
      ..strokeWidth = 1;
    for (final voto in [30.0, 24.0, 18.0]) {
      final y = ordinata(voto);
      canvas.drawLine(
        Offset(margineSinistro, y),
        Offset(size.width - margineDestro, y),
        pennaGriglia,
      );
      final testo = TextPainter(
        text: TextSpan(
          text: voto.toInt().toString(),
          style: const TextStyle(
            fontSize: 9,
            color: PaletteLibretto.attenuato,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      testo.paint(canvas, Offset(0, y - testo.height / 2));
    }

    // Linea dei voti.
    if (voti.length > 1) {
      final percorso = Path()
        ..moveTo(ascissa(0), ordinata(voti[0]));
      for (var i = 1; i < voti.length; i++) {
        percorso.lineTo(ascissa(i), ordinata(voti[i]));
      }
      final pennaLinea = Paint()
        ..color = PaletteLibretto.blu
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(percorso, pennaLinea);
    }

    // Punti: verde solo per la lode.
    for (var i = 0; i < voti.length; i++) {
      final conLode = i < lodi.length && lodi[i];
      final pennaPunto = Paint()
        ..color = conLode ? PaletteLibretto.verde : PaletteLibretto.blu;
      canvas.drawCircle(
        Offset(ascissa(i), ordinata(voti[i])),
        conLode ? 4 : 3.5,
        pennaPunto,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GraficoVotiPainter oldDelegate) {
    return oldDelegate.voti != voti || oldDelegate.lodi != lodi;
  }
}
