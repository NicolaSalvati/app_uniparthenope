import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../main.dart';
import '../../model/studentService/check_appello_data.dart';
import '../../model/studentService/reservation_data.dart';
import '../../provider/check_exam_provider.dart';
import '../../provider/exam_provider.dart';
import '../../utilityFunctions/exam_utils_function.dart';
import '../../utilityFunctions/student_utils_function.dart';
import '../../widget/bottom_nav_bar.dart';
import '../../widget/compact_loading_dialog.dart';
import '../../widget/custom_loading_indicator.dart';

/// Colori della schermata Esami.
/// Il blu istituzionale (#073665) e' quello ufficiale dell'app;
/// i neutri riprendono la palette della Home studente.
class PaletteEsami {
  static const Color blu = Color(0xFF0A4787);
  static const Color bluScuro = Color(0xFF073665);
  static const Color bluChiaro = Color(0xFF0B4F8A);
  static const Color bluTenue = Color(0xFFEAF1F8);
  static const Color bluTenue2 = Color(0xFFDDE9F5);
  static const Color testo = Color(0xFF101828);
  static const Color secondario = Color(0xFF667085);
  static const Color attenuato = Color(0xFF98A2B3);
  static const Color linea = Color(0xFFE4E7EC);
  static const Color superficie = Color(0xFFF7F8FA);
  static const Color verde = Color(0xFF158A50);
  static const Color verdeTenue = Color(0xFFE7F5EE);
  static const Color rosso = Color(0xFFB3261E);
  static const Color rossoTenue = Color(0xFFFBEAE9);
  static const Color oro = Color(0xFFC3A356);
  static const Color oroTenue = Color(0xFFFdf6E7);
}

const List<String> _mesiBrevi = <String>[
  'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU',
  'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC',
];

const List<String> _mesiEstesi = <String>[
  'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno',
  'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre',
];

/// Interpreta le date restituite da Esse3 nei vari formati possibili.
DateTime? _leggiData(String? valore) {
  if (valore == null || valore.trim().isEmpty) return null;
  final testo = valore.trim();
  final iso = DateTime.tryParse(testo.replaceAll('/', '-'));
  if (iso != null) return iso;
  for (final formato in <String>[
    'yyyy/MM/dd HH:mm',
    'yyyy-MM-dd HH:mm',
    'yyyy/MM/dd',
    'yyyy-MM-dd',
    'dd/MM/yyyy HH:mm',
    'dd/MM/yyyy',
  ]) {
    try {
      return DateFormat(formato).parseStrict(testo);
    } catch (_) {}
  }
  return null;
}

String _oraDa(DateTime? data) {
  if (data == null || (data.hour == 0 && data.minute == 0)) return '';
  return DateFormat('HH:mm').format(data);
}

/// Converte i numeri romani nei nomi degli esami in numeri arabi
/// (es. "PROGRAMMAZIONE II" diventa "PROGRAMMAZIONE 2").
String _convertiNumeriRomani(String nome) {
  var risultato = nome;
  const romani = <String, String>{
    'VIII': '8',
    'VII': '7',
    'VI': '6',
    'IX': '9',
    'IV': '4',
    'III': '3',
    'II': '2',
    'X': '10',
    'V': '5',
  };
  romani.forEach((romano, numero) {
    risultato = risultato.replaceAll(RegExp('\\b$romano\\b'), numero);
  });
  // La "I" da sola diventa "1" solo a fine nome o prima di una "E"
  // (es. "ANALISI I E LABORATORIO"), per non toccare l'articolo "I".
  risultato = risultato.replaceAll(RegExp(r'\bI$'), '1');
  risultato = risultato.replaceAll(RegExp(r'\bI(?=\s+E\b)'), '1');
  return risultato;
}

/// Schermata Esami dello studente.
///
/// Header blu istituzionale, tre sezioni (Prenotati, Disponibili, Scaduti)
/// gestite da un controllo a segmenti e card "Prossimo appello" mostrata
/// solo sotto l'elenco delle prenotazioni attive.
class ReservationPage extends StatefulWidget {
  const ReservationPage({super.key});

  @override
  State<ReservationPage> createState() => _ReservationPageState();
}

class _ReservationPageState extends State<ReservationPage> {
  int _sezione = 0; // 0 = Prenotati, 1 = Disponibili, 2 = Scaduti
  String _ricerca = '';
  bool _soloAperti = true;
  bool _appelliRichiesti = false;
  final TextEditingController _controllerRicerca = TextEditingController();
  final Set<String> _righeEspanse = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _caricaAppelli());
  }

  @override
  void dispose() {
    _controllerRicerca.dispose();
    super.dispose();
  }

  /// Carica gli appelli disponibili (sezione "Disponibili").
  Future<void> _caricaAppelli({bool forceRefresh = false}) async {
    if (_appelliRichiesti && !forceRefresh) return;
    _appelliRichiesti = true;

    final providerAppelli =
        Provider.of<CheckDateExamProvider>(context, listen: false);
    final contesto =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (!mounted || contesto == null) return;

    try {
      await providerAppelli.fetchAllAppelliStudent(
        userId: contesto.user.userId!,
        password: contesto.password,
        cdsId: contesto.cdsId,
        courseList: contesto.courseList,
        forceRefresh: forceRefresh,
      );
    } catch (_) {
      // L'errore viene esposto dal provider; la sezione mostra il messaggio.
    }
  }

  // ---------------------------------------------------------------------
  // Suddivisione prenotazioni
  // ---------------------------------------------------------------------

  List<ReservationInfo> _prenotati(List<ReservationInfo> prenotazioni) {
    final adesso = DateTime.now();
    final lista = prenotazioni.where((p) {
      final data = _leggiData(p.dataEsa);
      return data != null && !data.isBefore(adesso);
    }).toList()
      ..sort((a, b) => _leggiData(a.dataEsa)!.compareTo(_leggiData(b.dataEsa)!));
    return lista;
  }

  List<ReservationInfo> _scaduti(List<ReservationInfo> prenotazioni) {
    final adesso = DateTime.now();
    final limite = DateTime(adesso.year, adesso.month - 3, adesso.day);
    final lista = prenotazioni.where((p) {
      final data = _leggiData(p.dataEsa);
      return data != null && data.isBefore(adesso) && !data.isBefore(limite);
    }).toList()
      ..sort((a, b) => _leggiData(b.dataEsa)!.compareTo(_leggiData(a.dataEsa)!));
    return lista;
  }

  List<CheckAppello> _disponibiliFiltrati(List<CheckAppello> appelli) {
    var lista = appelli;
    if (_soloAperti) {
      lista = lista.where((a) => a.stato == 'P').toList();
    }
    if (_ricerca.isNotEmpty) {
      final query = _ricerca.toLowerCase();
      lista = lista
          .where((a) => (a.esame ?? '').toLowerCase().contains(query))
          .toList();
    }
    return lista;
  }

  // ---------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final prenotazioni =
        Provider.of<ExamDataProvider>(context).allReservationInfo;
    final providerAppelli = Provider.of<CheckDateExamProvider>(context);

    return Scaffold(
      backgroundColor: PaletteEsami.superficie,
      extendBody: true,
      body: Column(
        children: [
          _intestazione(context),
          Expanded(
            child: prenotazioni == null
                ? Center(
                    child: SizedBox(
                      width: 200,
                      height: 200,
                      child: CustomLoadingIndicator(
                        text: AppLocalizations.of(context)
                            .translate('loading_reservation'),
                        slowText: AppLocalizations.of(context)
                            .translate('loading_reservation_slow'),
                        myColor: PaletteEsami.blu,
                      ),
                    ),
                  )
                : _contenuto(context, prenotazioni, providerAppelli),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBarComponent(),
    );
  }

  /// Header blu istituzionale con eyebrow e titolo.
  Widget _intestazione(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PaletteEsami.blu, PaletteEsami.bluScuro],
        ),
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 14,
        left: 18,
        right: 18,
        bottom: 18,
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AREA STUDENTE',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Appelli',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _contenuto(
    BuildContext context,
    List<ReservationInfo> prenotazioni,
    CheckDateExamProvider providerAppelli,
  ) {
    final prenotati = _prenotati(prenotazioni);
    final scaduti = _scaduti(prenotazioni);
    final apertiTotali =
        providerAppelli.allAppelliStudent.where((a) => a.stato == 'P').length;

    return RefreshIndicator(
      color: PaletteEsami.blu,
      onRefresh: () => _caricaAppelli(forceRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          MediaQuery.paddingOf(context).bottom + 112,
        ),
        children: [
          _controlloSegmenti(
            conteggi: <int>[
              prenotati.length,
              apertiTotali,
              scaduti.length,
            ],
          ),
          const SizedBox(height: 14),
          if (_sezione == 0) ..._sezionePrenotati(prenotati),
          if (_sezione == 1)
            ..._sezioneDisponibili(context, providerAppelli),
          if (_sezione == 2) ..._sezioneScaduti(scaduti),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Controllo a segmenti
  // ---------------------------------------------------------------------

  Widget _controlloSegmenti({required List<int> conteggi}) {
    const etichette = <String>['Prenotati', 'Disponibili', 'Scaduti'];
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PaletteEsami.linea),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F101828),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: List.generate(3, (indice) {
          final attivo = _sezione == indice;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _sezione = indice),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: attivo ? PaletteEsami.blu : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      etichette[indice],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: attivo
                            ? Colors.white
                            : PaletteEsami.secondario,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: attivo
                            ? Colors.white.withValues(alpha: 0.18)
                            : PaletteEsami.bluTenue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${conteggi[indice]}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: attivo ? Colors.white : PaletteEsami.blu,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Sezione Prenotati (+ card "Prossimo appello")
  // ---------------------------------------------------------------------

  List<Widget> _sezionePrenotati(List<ReservationInfo> prenotati) {
    if (prenotati.isEmpty) {
      return [
        _messaggioVuoto(
          icona: Icons.event_available_outlined,
          titolo: 'Nessuna prenotazione attiva',
          descrizione:
              'Prenota un appello dalla sezione Disponibili: lo troverai qui.',
        ),
      ];
    }

    return [
      _cardLista(
        prenotati
            .map((p) => _rigaPrenotazione(p, cancellabile: true))
            .toList(),
      ),
      const SizedBox(height: 16),
      _cardProssimoAppello(prenotati.first),
    ];
  }

  Widget _cardLista(List<Widget> righe) {
    final figli = <Widget>[];
    for (var i = 0; i < righe.length; i++) {
      figli.add(righe[i]);
      if (i < righe.length - 1) {
        figli.add(const Divider(
            height: 1, thickness: 1, color: PaletteEsami.linea));
      }
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PaletteEsami.linea),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F101828),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(children: figli),
    );
  }

  Widget _rigaPrenotazione(ReservationInfo prenotazione,
      {required bool cancellabile, bool scaduta = false}) {
    final data = _leggiData(prenotazione.dataEsa);
    final chiave =
        '${prenotazione.appId}-${prenotazione.adId}-${prenotazione.dataEsa}';
    final espansa = _righeEspanse.contains(chiave);

    var titolo = prenotazione.nomeAppello?.split(' CFU')[0] ?? '';
    if (titolo.trim().isEmpty) titolo = 'Esame';
    titolo = toCamelCase(_convertiNumeriRomani(titolo));

    var docente =
        '${toCamelCase(prenotazione.nomePres ?? '')} ${toCamelCase(prenotazione.cognomePres ?? '')}'
            .trim();
    final aula = (prenotazione.aulaDes ?? '').trim();
    final stato = (prenotazione.statoDes ?? '').trim();

    return InkWell(
      onTap: () => setState(() {
        espansa ? _righeEspanse.remove(chiave) : _righeEspanse.add(chiave);
      }),
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _quadratinoData(data, attenuato: scaduta),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titolo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: PaletteEsami.testo,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (docente.isNotEmpty) 'Prof. $docente',
                          if (aula.isNotEmpty) aula,
                        ].join('  ·  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: PaletteEsami.secondario,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (scaduta)
                  _pillola('Concluso',
                      sfondo: PaletteEsami.superficie,
                      colore: PaletteEsami.secondario)
                else if (stato.isNotEmpty)
                  _pillola(stato),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: espansa ? 0.5 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: PaletteEsami.attenuato,
                  ),
                ),
              ],
            ),
            if (espansa) ...[
              const SizedBox(height: 12),
              _dettagliPrenotazione(prenotazione,
                  cancellabile: cancellabile, data: data),
            ],
          ],
        ),
      ),
    );
  }

  Widget _quadratinoData(DateTime? data, {bool attenuato = false}) {
    final Color sfondo =
        attenuato ? PaletteEsami.superficie : PaletteEsami.bluTenue;
    final Color bordo =
        attenuato ? PaletteEsami.linea : PaletteEsami.bluTenue2;
    final Color principale =
        attenuato ? PaletteEsami.secondario : PaletteEsami.blu;
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: sfondo,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: bordo),
      ),
      child: data == null
          ? Icon(Icons.event_outlined, color: principale, size: 20)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${data.day}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: principale,
                    height: 1.05,
                  ),
                ),
                Text(
                  _mesiBrevi[data.month - 1],
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: PaletteEsami.secondario,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _pillola(String testo, {Color? sfondo, Color? colore}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: sfondo ?? PaletteEsami.verdeTenue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        testo,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: colore ?? PaletteEsami.verde,
        ),
      ),
    );
  }

  Widget _dettagliPrenotazione(ReservationInfo prenotazione,
      {required bool cancellabile, DateTime? data}) {
    final ora = _oraDa(data);
    final edificio = prenotazione.edificioDes != null &&
            prenotazione.edificioDes != EdificioDes.empty
        ? edificioDesValues.reverse[prenotazione.edificioDes] ?? ''
        : '';
    final iscritti = prenotazione.numIscritti ?? 0;
    final note = (prenotazione.note ?? '').trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PaletteEsami.superficie,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ora.isNotEmpty) _rigaDettaglio(Icons.schedule_rounded, 'Ora $ora'),
          if (edificio.isNotEmpty)
            _rigaDettaglio(Icons.location_on_outlined, toCamelCase(edificio)),
          if (iscritti > 0)
            _rigaDettaglio(Icons.groups_outlined, '$iscritti iscritti'),
          if (note.isNotEmpty) _rigaDettaglio(Icons.notes_rounded, note),
          const SizedBox(height: 10),
          Row(
            children: [
              _bottoneMini(
                icona: Icons.info_outline_rounded,
                etichetta: 'Dettagli',
                onTap: () =>
                    _apriDettagli(prenotazione, cancellabile: cancellabile),
              ),
              const SizedBox(width: 8),
              if (cancellabile)
                _bottoneMini(
                  icona: Icons.close_rounded,
                  etichetta: 'Cancella',
                  distruttivo: true,
                  onTap: () => _cancellaPrenotazione(prenotazione),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rigaDettaglio(IconData icona, String testo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icona, size: 15, color: PaletteEsami.attenuato),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              testo,
              style: const TextStyle(
                fontSize: 12.5,
                color: PaletteEsami.secondario,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottoneMini({
    required IconData icona,
    required String etichetta,
    required VoidCallback onTap,
    bool distruttivo = false,
    bool pieno = false,
  }) {
    final Color sfondo = pieno
        ? PaletteEsami.blu
        : distruttivo
            ? PaletteEsami.rossoTenue
            : PaletteEsami.bluTenue;
    final Color colore = pieno
        ? Colors.white
        : distruttivo
            ? PaletteEsami.rosso
            : PaletteEsami.blu;
    return Material(
      color: sfondo,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icona, size: 15, color: colore),
              const SizedBox(width: 6),
              Text(
                etichetta,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: colore,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Card "Prossimo appello": visibile solo nella sezione Prenotati,
  /// sotto l'elenco delle prenotazioni.
  Widget _cardProssimoAppello(ReservationInfo prenotazione) {
    final data = _leggiData(prenotazione.dataEsa);
    var titolo = prenotazione.nomeAppello?.split(' CFU')[0] ?? 'Esame';
    titolo = toCamelCase(_convertiNumeriRomani(titolo));
    var docente =
        '${toCamelCase(prenotazione.nomePres ?? '')} ${toCamelCase(prenotazione.cognomePres ?? '')}'
            .trim();
    final aula = (prenotazione.aulaDes ?? '').trim();
    final ora = _oraDa(data);

    String dataEstesa = '';
    if (data != null) {
      dataEstesa = '${data.day} ${_mesiEstesi[data.month - 1]}';
      dataEstesa =
          dataEstesa[0].toUpperCase() + dataEstesa.substring(1);
      if (ora.isNotEmpty) dataEstesa = '$dataEstesa · $ora';
    }

    String conto = '';
    if (data != null) {
      final oggi = DateTime.now();
      final giorni = DateTime(data.year, data.month, data.day)
          .difference(DateTime(oggi.year, oggi.month, oggi.day))
          .inDays;
      conto = giorni <= 0
          ? 'Oggi'
          : giorni == 1
              ? 'Domani'
              : 'Tra $giorni giorni';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PaletteEsami.bluTenue2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14083A66),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'PROSSIMO APPELLO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: PaletteEsami.blu,
                  ),
                ),
              ),
              if (conto.isNotEmpty)
                _pillola(conto,
                    sfondo: PaletteEsami.bluTenue, colore: PaletteEsami.blu),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            titolo,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: PaletteEsami.testo,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.event_rounded,
                  size: 16, color: PaletteEsami.blu),
              const SizedBox(width: 6),
              Text(
                dataEstesa.isNotEmpty ? dataEstesa : 'Data da definire',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: PaletteEsami.blu,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: PaletteEsami.verde,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                'PRENOTATO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: PaletteEsami.verde,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (aula.isNotEmpty) ...[
                const Icon(Icons.location_on_outlined,
                    size: 15, color: PaletteEsami.attenuato),
                const SizedBox(width: 4),
                Text(
                  aula,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: PaletteEsami.secondario,
                  ),
                ),
                const SizedBox(width: 14),
              ],
              if (docente.isNotEmpty)
                Expanded(
                  child: Text(
                    'Prof. $docente',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: PaletteEsami.secondario,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _bottoneMini(
                icona: Icons.calendar_month_rounded,
                etichetta: 'Calendario',
                onTap: () => _aggiungiACalendario(titolo, data, aula),
              ),
              const SizedBox(width: 8),
              _bottoneMini(
                icona: Icons.phone_outlined,
                etichetta: 'Docente',
                onTap: () => _apriDettagli(prenotazione),
              ),
              const SizedBox(width: 8),
              _bottoneMini(
                icona: Icons.close_rounded,
                etichetta: 'Cancella',
                distruttivo: true,
                onTap: () => _cancellaPrenotazione(prenotazione),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Sezione Disponibili
  // ---------------------------------------------------------------------

  List<Widget> _sezioneDisponibili(
    BuildContext context,
    CheckDateExamProvider providerAppelli,
  ) {
    if (providerAppelli.isLoading) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: Center(
            child: SizedBox(
              width: 180,
              height: 180,
              child: CustomLoadingIndicator(
                text: AppLocalizations.of(context).translate('loading_exams'),
                slowText: AppLocalizations.of(context)
                    .translate('loading_exams_slow'),
                myColor: PaletteEsami.blu,
              ),
            ),
          ),
        ),
      ];
    }

    final filtrati = _disponibiliFiltrati(providerAppelli.allAppelliStudent);

    return [
      Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PaletteEsami.linea),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded,
                      size: 19, color: PaletteEsami.attenuato),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _controllerRicerca,
                      onChanged: (valore) =>
                          setState(() => _ricerca = valore),
                      decoration: const InputDecoration(
                        hintText: 'Cerca un esame…',
                        hintStyle: TextStyle(
                          fontSize: 13.5,
                          color: PaletteEsami.attenuato,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: PaletteEsami.testo,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() => _soloAperti = !_soloAperti),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: _soloAperti ? PaletteEsami.blu : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color:
                      _soloAperti ? PaletteEsami.blu : PaletteEsami.linea,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: _soloAperti
                        ? Colors.white
                        : PaletteEsami.secondario,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Aperti',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _soloAperti
                          ? Colors.white
                          : PaletteEsami.secondario,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (providerAppelli.errorMessage != null &&
          providerAppelli.allAppelliStudent.isEmpty)
        _messaggioVuoto(
          icona: Icons.error_outline_rounded,
          titolo: 'Impossibile caricare gli appelli',
          descrizione: 'Trascina verso il basso per riprovare.',
        )
      else if (filtrati.isEmpty)
        _messaggioVuoto(
          icona: Icons.event_busy_outlined,
          titolo: 'Nessun appello disponibile',
          descrizione: _soloAperti
              ? 'Nessun appello con iscrizioni aperte al momento. Disattiva il filtro Aperti per vederli tutti.'
              : 'Ritorna più tardi per controllare gli appelli disponibili.',
        )
      else
        _cardLista(filtrati.map(_rigaAppello).toList()),
    ];
  }

  Widget _rigaAppello(CheckAppello appello) {
    final aperto = appello.stato == 'P';
    final data = _leggiData(appello.dataEsame);
    final titolo =
        toCamelCase(_convertiNumeriRomani((appello.esame ?? 'Esame').trim()));
    final docente = toCamelCase((appello.docenteCompleto ?? '').trim());
    final iscritti = appello.numIscritti ?? 0;

    return InkWell(
      onTap: () => _apriDettagliAppello(appello),
      borderRadius: BorderRadius.circular(20),
      child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _quadratinoData(data),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nome completo dell'esame, senza tagli.
                Text(
                  titolo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: PaletteEsami.testo,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (docente.isNotEmpty) 'Prof. $docente',
                    if (iscritti > 0) '$iscritti iscritti',
                    if (!aperto) 'Iscrizioni chiuse',
                  ].join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: PaletteEsami.secondario,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          aperto
              ? _bottoneMini(
                  icona: Icons.add_rounded,
                  etichetta: 'Prenota',
                  pieno: true,
                  onTap: () => _prenotaAppello(appello),
                )
              : _pillola('Chiuso',
                  sfondo: PaletteEsami.superficie,
                  colore: PaletteEsami.attenuato),
        ],
      ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Sezione Scaduti
  // ---------------------------------------------------------------------

  List<Widget> _sezioneScaduti(List<ReservationInfo> scaduti) {
    if (scaduti.isEmpty) {
      return [
        _messaggioVuoto(
          icona: Icons.history_rounded,
          titolo: 'Nessuna prenotazione scaduta',
          descrizione:
              'Qui trovi le prenotazioni degli ultimi 3 mesi ormai passate.',
        ),
      ];
    }

    return [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(
          'Prenotazioni passate degli ultimi 3 mesi.',
          style: TextStyle(
            fontSize: 13,
            color: PaletteEsami.secondario,
          ),
        ),
      ),
      _cardLista(
        scaduti
            .map((p) =>
                _rigaPrenotazione(p, cancellabile: false, scaduta: true))
            .toList(),
      ),
    ];
  }

  // ---------------------------------------------------------------------
  // Stato vuoto
  // ---------------------------------------------------------------------

  Widget _messaggioVuoto({
    required IconData icona,
    required String titolo,
    required String descrizione,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PaletteEsami.linea),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: PaletteEsami.bluTenue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icona, color: PaletteEsami.blu, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            titolo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: PaletteEsami.testo,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            descrizione,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: PaletteEsami.secondario,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Azioni
  // ---------------------------------------------------------------------

  /// Foglio con i dettagli di una prenotazione, in linea con il design
  /// della schermata (intestazione blu + righe ordinate).
  void _apriDettagli(ReservationInfo prenotazione,
      {bool cancellabile = false}) {
    final data = _leggiData(prenotazione.dataEsa);
    final ora = _oraDa(data);
    var titolo = prenotazione.nomeAppello?.split(' CFU')[0] ?? '';
    if (titolo.trim().isEmpty) titolo = 'Esame';
    titolo = toCamelCase(_convertiNumeriRomani(titolo));
    final docente =
        '${toCamelCase(prenotazione.nomePres ?? '')} ${toCamelCase(prenotazione.cognomePres ?? '')}'
            .trim();
    final stato = (prenotazione.statoDes ?? '').trim();
    final aula = (prenotazione.aulaDes ?? '').trim();
    final edificio = prenotazione.edificioDes != null &&
            prenotazione.edificioDes != EdificioDes.empty
        ? toCamelCase(
            edificioDesValues.reverse[prenotazione.edificioDes] ?? '')
        : '';
    final tipoProva = (prenotazione.desApp ?? '').trim();
    final note = (prenotazione.note ?? '').trim();
    final iscritti = prenotazione.numIscritti ?? 0;

    _apriFoglioDettagli(
      titolo: titolo,
      pillola: stato.isNotEmpty ? stato : 'Prenotato',
      righe: [
        _RigaFoglio(
            Icons.calendar_today_outlined,
            'Data',
            data != null
                ? DateFormat('dd/MM/yyyy').format(data)
                : 'Non disponibile'),
        if (ora.isNotEmpty)
          _RigaFoglio(Icons.access_time_rounded, 'Ora', ora),
        if (docente.isNotEmpty)
          _RigaFoglio(Icons.school_outlined, 'Docente', 'Prof. $docente'),
        if (aula.isNotEmpty)
          _RigaFoglio(Icons.location_on_outlined, 'Aula', aula),
        if (edificio.isNotEmpty)
          _RigaFoglio(Icons.apartment_rounded, 'Edificio', edificio),
        if (tipoProva.isNotEmpty)
          _RigaFoglio(Icons.assignment_outlined, 'Tipo di prova', tipoProva),
        if (iscritti > 0)
          _RigaFoglio(Icons.groups_outlined, 'Iscritti', '$iscritti'),
        if (note.isNotEmpty) _RigaFoglio(Icons.notes_rounded, 'Note', note),
      ],
      azione: cancellabile
          ? _AzioneFoglio(
              etichetta: 'Cancella prenotazione',
              icona: Icons.close_rounded,
              distruttiva: true,
              onTap: () => _cancellaPrenotazione(prenotazione),
            )
          : null,
    );
  }

  /// Foglio con i dettagli di un appello disponibile.
  void _apriDettagliAppello(CheckAppello appello) {
    final aperto = appello.stato == 'P';
    final titolo =
        toCamelCase(_convertiNumeriRomani((appello.esame ?? 'Esame').trim()));
    final docente = toCamelCase((appello.docenteCompleto ?? '').trim());
    final statoDes = (appello.statoDes ?? '').trim();
    final descrizione = (appello.descrizione ?? '').trim();
    final note = (appello.note ?? '').trim();
    final iscritti = appello.numIscritti ?? 0;

    _apriFoglioDettagli(
      titolo: titolo,
      pillola: statoDes.isNotEmpty
          ? toCamelCase(statoDes)
          : (aperto ? 'Prenotazioni Aperte' : 'Prenotazioni Chiuse'),
      righe: [
        _RigaFoglio(Icons.calendar_today_outlined, 'Data',
            _formattaGiorno(appello.dataEsame)),
        _RigaFoglio(Icons.play_circle_outline_rounded,
            'Apertura prenotazioni', _formattaGiorno(appello.dataInizio)),
        _RigaFoglio(Icons.stop_circle_outlined, 'Chiusura prenotazioni',
            _formattaGiorno(appello.dataFine)),
        if (docente.isNotEmpty)
          _RigaFoglio(Icons.school_outlined, 'Docente', 'Prof. $docente'),
        _RigaFoglio(Icons.groups_outlined, 'Iscritti', '$iscritti'),
        if (descrizione.isNotEmpty)
          _RigaFoglio(
              Icons.description_outlined, 'Descrizione', descrizione),
        if (note.isNotEmpty) _RigaFoglio(Icons.notes_rounded, 'Note', note),
      ],
      azione: aperto
          ? _AzioneFoglio(
              etichetta: 'Prenota appello',
              icona: Icons.check_circle_rounded,
              onTap: () => _prenotaAppello(appello),
            )
          : null,
    );
  }

  String _formattaGiorno(String? grezzo) {
    final data = _leggiData(grezzo);
    if (data == null) {
      final testo = (grezzo ?? '').trim();
      return testo.isEmpty ? 'Non disponibile' : testo;
    }
    final ora = _oraDa(data);
    final giorno = DateFormat('dd/MM/yyyy').format(data);
    return ora.isEmpty ? giorno : '$giorno · $ora';
  }

  /// Struttura comune dei fogli di dettaglio (prenotazioni e appelli):
  /// maniglia, intestazione blu con nome completo e stato, righe ordinate
  /// icona + etichetta + valore, eventuale azione principale in fondo.
  void _apriFoglioDettagli({
    required String titolo,
    required String pillola,
    required List<_RigaFoglio> righe,
    _AzioneFoglio? azione,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (contestoFoglio) {
        final altezzaMassima =
            MediaQuery.sizeOf(contestoFoglio).height * 0.85;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: altezzaMassima),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: PaletteEsami.linea,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [PaletteEsami.bluChiaro, PaletteEsami.blu],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Nome completo dell'esame, senza tagli.
                        Text(
                          titolo,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            pillola,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: righe
                            .map(
                              (riga) => Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 16),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Icon(riga.icona,
                                        size: 20,
                                        color: PaletteEsami.bluChiaro),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            riga.etichetta,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  PaletteEsami.bluChiaro,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            riga.valore,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              height: 1.35,
                                              color: PaletteEsami.testo,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  if (azione != null) ...[
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(contestoFoglio).pop();
                          azione.onTap();
                        },
                        icon: Icon(azione.icona, size: 18),
                        label: Text(
                          azione.etichetta,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: azione.distruttiva
                              ? PaletteEsami.rosso
                              : PaletteEsami.bluChiaro,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding:
                              const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Apre il calendario (modello evento Google Calendar via browser).
  Future<void> _aggiungiACalendario(
      String titolo, DateTime? data, String aula) async {
    if (data == null) return;
    final inizio = DateFormat("yyyyMMdd'T'HHmmss").format(data);
    final fine = DateFormat("yyyyMMdd'T'HHmmss")
        .format(data.add(const Duration(hours: 2)));
    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': 'Esame: $titolo',
      'dates': '$inizio/$fine',
      if (aula.isNotEmpty) 'location': aula,
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Conferma e cancella una prenotazione tramite Esse3.
  Future<void> _cancellaPrenotazione(ReservationInfo prenotazione) async {
    final localizations = AppLocalizations.of(context);
    final titolo =
        toCamelCase(_convertiNumeriRomani(
            prenotazione.nomeAppello?.split(' CFU')[0] ?? 'Esame'));

    final conferma = await _dialogConferma(
      titolo: 'Annullare la prenotazione?',
      messaggio:
          'Perderai il posto per l\'appello di $titolo. Potrai prenotarti di nuovo finché le iscrizioni restano aperte.',
      etichettaConferma: 'Sì, cancella',
      distruttivo: true,
    );
    if (conferma != true || !mounted) return;

    final providerAppelli =
        Provider.of<CheckDateExamProvider>(context, listen: false);
    final contesto =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (!mounted) return;

    final stuId = contesto?.stuId;
    if (contesto == null ||
        stuId == null ||
        stuId == 0 ||
        prenotazione.adId == null ||
        prenotazione.appId == null ||
        prenotazione.adId == 0 ||
        prenotazione.appId == 0) {
      _dialogEsito(
        successo: false,
        messaggio:
            localizations.translate('reservation_or_user_data_unavailable'),
      );
      return;
    }

    showCompactLoadingDialog(
      context,
      message: localizations.translate('cancel_reservation_loading'),
      slowMessage:
          localizations.translate('cancel_reservation_loading_slow'),
    );

    try {
      final risultato = await providerAppelli.cancelExamReservation(
        userId: contesto.user.userId!,
        password: contesto.password,
        cdsId: contesto.cdsId,
        adId: prenotazione.adId!,
        appId: prenotazione.appId!,
        stuId: stuId,
        dettaglioTratto: contesto.dettaglioTratto,
        courseList: contesto.courseList,
      );

      if (risultato.isSuccess) {
        if (mounted) {
          await StudentUtils.allReservationStudent(context, contesto.user);
        }
        if (mounted) Navigator.of(context).pop();
        if (mounted) {
          _dialogEsito(
            successo: true,
            messaggio:
                localizations.translate('cancel_reservation_success'),
          );
        }
      } else if (mounted) {
        Navigator.of(context).pop();
        _dialogEsito(
          successo: false,
          messaggio: risultato.errorMessage ??
              localizations.translate('cancel_reservation_error'),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        _dialogEsito(
          successo: false,
          messaggio:
              '${localizations.translate('cancel_reservation_error')}: $e',
        );
      }
    }
  }

  /// Conferma e prenota un appello tramite Esse3.
  Future<void> _prenotaAppello(CheckAppello appello) async {
    final localizations = AppLocalizations.of(context);
    final titolo =
        toCamelCase(_convertiNumeriRomani((appello.esame ?? 'Esame').trim()));

    if (appello.adId == null || appello.appId == null) {
      _dialogEsito(
        successo: false,
        messaggio: localizations.translate('invalid_exam_data'),
      );
      return;
    }

    final dettagli = <String>[
      if ((appello.dataEsame ?? '').isNotEmpty) 'Data: ${appello.dataEsame}',
      if ((appello.docenteCompleto ?? '').isNotEmpty)
        'Docente: ${toCamelCase(appello.docenteCompleto!)}',
    ];
    final conferma = await _dialogConferma(
      titolo: 'Confermi la prenotazione?',
      messaggio: [
        titolo,
        ...dettagli,
      ].join('\n'),
      etichettaConferma: 'Prenota',
    );
    if (conferma != true || !mounted) return;

    final providerAppelli =
        Provider.of<CheckDateExamProvider>(context, listen: false);
    final contesto =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (!mounted) return;

    if (contesto == null) {
      _dialogEsito(
        successo: false,
        messaggio: localizations.translate('user_data_unavailable'),
      );
      return;
    }

    showCompactLoadingDialog(
      context,
      message: localizations.translate('booking_exam_loading'),
      slowMessage: localizations.translate('booking_exam_loading_slow'),
    );

    try {
      final risultato = await providerAppelli.bookExamAppello(
        userId: contesto.user.userId!,
        password: contesto.password,
        cdsId: contesto.cdsId,
        adId: appello.adId!,
        appId: appello.appId!,
        dettaglioTratto: contesto.dettaglioTratto,
        courseList: contesto.courseList,
      );

      if (risultato.isSuccess) {
        if (mounted) {
          await StudentUtils.allReservationStudent(context, contesto.user);
        }
        if (mounted) Navigator.of(context).pop();
        if (mounted) {
          setState(() => _sezione = 0);
          _dialogEsito(
            successo: true,
            messaggio: localizations.translate('booking_exam_success'),
          );
        }
      } else if (mounted) {
        Navigator.of(context).pop();
        _dialogEsito(
          successo: false,
          messaggio: risultato.errorMessage ??
              localizations.translate('booking_exam_error'),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        _dialogEsito(
          successo: false,
          messaggio:
              '${localizations.translate('unexpected_error')}: $e',
        );
      }
    }
  }

  // ---------------------------------------------------------------------
  // Dialoghi
  // ---------------------------------------------------------------------

  Future<bool?> _dialogConferma({
    required String titolo,
    required String messaggio,
    required String etichettaConferma,
    bool distruttivo = false,
  }) {
    final accento = distruttivo ? PaletteEsami.rosso : PaletteEsami.blu;
    return showDialog<bool>(
      context: context,
      builder: (contestoDialogo) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titolo,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: PaletteEsami.testo,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                messaggio,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: PaletteEsami.secondario,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.of(contestoDialogo).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PaletteEsami.secondario,
                        side: const BorderSide(color: PaletteEsami.linea),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: const Text('Annulla'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.of(contestoDialogo).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accento,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: Text(etichettaConferma),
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

  void _dialogEsito({required bool successo, required String messaggio}) {
    final accento =
        successo ? PaletteEsami.verde : PaletteEsami.rosso;
    showDialog(
      context: context,
      builder: (contestoDialogo) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: accento.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  successo
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  color: accento,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                messaggio,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: PaletteEsami.testo,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(contestoDialogo).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PaletteEsami.blu,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text('OK'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Riga informativa dei fogli di dettaglio (icona, etichetta, valore).
class _RigaFoglio {
  final IconData icona;
  final String etichetta;
  final String valore;
  const _RigaFoglio(this.icona, this.etichetta, this.valore);
}

/// Azione principale mostrata in fondo al foglio di dettaglio.
class _AzioneFoglio {
  final String etichetta;
  final IconData icona;
  final bool distruttiva;
  final VoidCallback onTap;
  const _AzioneFoglio({
    required this.etichetta,
    required this.icona,
    required this.onTap,
    this.distruttiva = false,
  });
}
