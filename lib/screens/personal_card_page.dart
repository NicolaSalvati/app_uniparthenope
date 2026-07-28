import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../provider/auth_provider.dart';
import '../service/api_student_service.dart';
import '../utilityFunctions/auth_utils_function.dart';
import '../widget/ServicesWidget/PersonalCardWidget/tessera_qr_widget.dart';
import '../widget/ServicesWidget/PersonalCardWidget/tessera_wallet.dart';
import '../widget/custom_loading_indicator.dart';

abstract class _ColoriTessera {
  static const Color sfondo = Color(0xFF0A4787);
  static const Color testo = Colors.white;
  static const Color testoSecondario = Color(0xE6FFFFFF);
  static const Color etichetta = Color(0x99FFFFFF);
  static const Color divisore = Color(0x2EFFFFFF);
  static const Color oro = Color(0xFFE7AB1B);
}

class PersonalCardPage extends StatefulWidget {
  const PersonalCardPage({super.key});

  @override
  State<PersonalCardPage> createState() => _PersonalCardPageState();
}

class _PersonalCardPageState extends State<PersonalCardPage> {
  bool _datiRichiesti = false;

  /// Dipartimento recuperato dal servizio carriere, usato solo se la
  /// deduzione dal corso di studio (immediata, senza rete) non basta.
  String? _dipartimentoDalServizio;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_datiRichiesti) {
      _datiRichiesti = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AuthUtilsFunction.qrCodeImg(context);
          _caricaDipartimento();
        }
      });
    }
  }

  /// Il dipartimento si deduce dal corso di studio, gia' disponibile in
  /// locale: e' il caso normale e non serve alcuna chiamata di rete. Se
  /// il corso non e' riconosciuto e la carriera non riporta gia' un
  /// dipartimento per esteso, si interroga il servizio carriere come
  /// ultimo ripiego (restituisce di solito la scuola di afferenza).
  Future<void> _caricaDipartimento() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final utente = authProvider.authenticatedUser?.user;
    final carriera = authProvider.selectedCareer;
    if (utente == null || carriera == null) {
      return;
    }

    final corso = carriera['cdsDes']?.toString();
    if (ApiStudentService.dipartimentoDaCorso(corso) != null) {
      return; // la build lo calcola gia' direttamente dal corso
    }

    final locale = carriera['strutturaDes']?.toString().trim() ?? '';
    if (locale.toLowerCase().contains('dipartimento')) {
      return; // gia' per esteso in carriera, nessuna chiamata necessaria
    }

    final ripiego =
        await ApiStudentService().studentDepartmentInfo(utente, context);
    if (mounted && ripiego != null) {
      setState(() => _dipartimentoDalServizio = ripiego);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final utente = authProvider.authenticatedUser?.user;
    final anagrafe = authProvider.anagrafeUser;
    final carriera = authProvider.selectedCareer;

    if (utente == null || anagrafe == null) {
      return const Scaffold(
        backgroundColor: _ColoriTessera.sfondo,
        body: Center(
          child: SizedBox(
            width: 240,
            height: 220,
            child: CustomLoadingIndicator(
              text: 'Caricamento tessera...',
              slowText: 'Sta impiegando più del previsto, un momento...',
              myColor: _ColoriTessera.testo,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _ColoriTessera.sfondo,
      body: Stack(
        children: [
          // La foto della sede e' gia' ritagliata a livello di file: i
          // palazzi arrivano ai bordi laterali dell'immagine. Qui va
          // appoggiata al bordo inferiore dello schermo (bottom: 0):
          // qualunque valore negativo taglierebbe la base dei palazzi.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _SedeAteneo(),
          ),

          SafeArea(
            child: Column(
              children: [
                // Piccolo margine che stacca il logo e la scritta
                // dell'ateneo dal bordo superiore, abbassandoli un po'.
                const SizedBox(height: 18),
                const _IntestazioneAteneo(),
                // Spazio che abbassa il blocco foto -> QR code rispetto
                // all'intestazione: proporzionale all'altezza dello
                // schermo e limitato, per non far finire il QR code sopra
                // la foto della sede.
                SizedBox(height: _spostamentoBlocco(context)),
                _IdentitaTitolare(
                  nomeCompleto:
                      _valore('${anagrafe.nome ?? ''} ${anagrafe.cognome ?? ''}'),
                  tipoTessera: _tipoTessera(utente.grpDes),
                ),
                const SizedBox(height: 12),
                _DatiTessera(
                  colonnaSinistra: [
                    _VoceTessera('Codice fiscale', _valore(anagrafe.codFis)),
                    _VoceTessera(
                      'Data di nascita',
                      _dataNascita(anagrafe.dataNascita),
                    ),
                    _VoceTessera(
                      'Matricola',
                      _matricola(
                        gruppo: utente.grpDes,
                        codiceDocente: utente.docenteId,
                        carriera: carriera,
                      ),
                    ),
                  ],
                  colonnaDestra: [
                    _VoceTessera(
                      'Corso di studio',
                      _valore(carriera?['cdsDes']?.toString()),
                    ),
                    _VoceTessera('Dipartimento', _dipartimento(carriera)),
                    _VoceTessera('Anno accademico', _annoAccademico()),
                  ],
                ),
                const SizedBox(height: 16),
                const TesseraQrWidget(dimensione: 150),
                const Spacer(),
              ],
            ),
          ),

          // Barra superiore trasparente: indietro a sinistra, aggiunta al
          // portafoglio digitale a destra. Il bottone wallet si nasconde
          // da solo dove la funzione non e' disponibile (es. web).
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, left: 8, right: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: _ColoriTessera.testo,
                      size: 26,
                    ),
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(
                          context, '/homePage', (route) => false);
                    },
                  ),
                  const BottoneWallet(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _valore(String? grezzo) {
    final testo = grezzo?.trim() ?? '';
    return testo.isEmpty ? '-' : testo;
  }

  /// Dipartimento da mostrare in tessera, in ordine di preferenza:
  /// 1. dedotto dal corso di studio (immediato, sempre aggiornato)
  /// 2. dicitura per esteso gia' presente in carriera
  /// 3. ripiego dal servizio carriere (di solito la scuola)
  /// 4. struttura generica eventualmente presente in carriera
  /// In ogni caso si toglie la parola "Dipartimento" dall'inizio del
  /// valore, perche' l'etichetta del campo la mostra gia'.
  String _dipartimento(Map<String, dynamic>? carriera) {
    final corso = carriera?['cdsDes']?.toString();
    final dedotto = ApiStudentService.dipartimentoDaCorso(corso);
    if (dedotto != null) {
      return _rimuoviPrefissoDipartimento(dedotto);
    }

    final locale = carriera?['strutturaDes']?.toString().trim() ?? '';
    if (locale.toLowerCase().contains('dipartimento')) {
      return _rimuoviPrefissoDipartimento(locale);
    }

    if (_dipartimentoDalServizio != null) {
      return _rimuoviPrefissoDipartimento(_valore(_dipartimentoDalServizio));
    }

    return _valore(locale);
  }

  /// L'etichetta del campo mostra gia' "DIPARTIMENTO": qui si toglie la
  /// parola (e il connettivo "di"/"dell'"/"delle") dall'inizio del
  /// valore, per evitare di leggerla due volte in tessera.
  String _rimuoviPrefissoDipartimento(String testo) {
    var pulito = testo.trim();
    final prefissoParola = RegExp(r'^dipartimento\b', caseSensitive: false);
    if (prefissoParola.hasMatch(pulito)) {
      pulito = pulito.replaceFirst(prefissoParola, '').trim();
      final connettivo = RegExp(
        r"^(di|dell['’]|delle|d['’])\s*",
        caseSensitive: false,
      );
      pulito = pulito.replaceFirst(connettivo, '').trim();
    }
    return pulito.isEmpty ? testo.trim() : pulito;
  }

  String _tipoTessera(String? gruppo) {
    switch (gruppo) {
      case 'Studenti':
        return 'Tessera studente';
      case 'Docenti':
        return 'Tessera docente';
      case 'PTA':
        return 'Tessera personale';
      default:
        return 'Tessera universitaria';
    }
  }

  String _matricola({
    required String? gruppo,
    required int? codiceDocente,
    required Map<String, dynamic>? carriera,
  }) {
    if (gruppo == 'Docenti') {
      return _valore(codiceDocente?.toString());
    }
    return _valore(carriera?['matricola']?.toString());
  }

  String _dataNascita(String? valoreGrezzo) {
    if (valoreGrezzo == null || valoreGrezzo.trim().isEmpty) {
      return '-';
    }
    final soloData = valoreGrezzo.trim().split(' ').first;
    final data = DateTime.tryParse(soloData);
    if (data == null) {
      return soloData;
    }
    final giorno = data.day.toString().padLeft(2, '0');
    final mese = data.month.toString().padLeft(2, '0');
    return '${giorno}/${mese}/${data.year}';
  }

  /// Quanto abbassare il blocco che va dalla foto del titolare fino al
  /// QR code. Si usa una frazione dell'altezza dello schermo, cosi' lo
  /// spostamento resta proporzionato sui vari dispositivi, con un tetto
  /// massimo per non invadere la foto della sede in basso.
  double _spostamentoBlocco(BuildContext context) {
    final altezza = MediaQuery.of(context).size.height;
    return (altezza * 0.045).clamp(12.0, 44.0);
  }

  String _annoAccademico() {
    final oggi = DateTime.now();
    final inizio = oggi.month >= 9 ? oggi.year : oggi.year - 1;
    return '${inizio}/${inizio + 1}';
  }
}

class _IntestazioneAteneo extends StatelessWidget {
  const _IntestazioneAteneo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/logoWhite.png',
          height: 52,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 8),
        const Text(
          'UNIVERSITÀ DEGLI STUDI DI NAPOLI',
          style: TextStyle(
            color: _ColoriTessera.etichetta,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'PARTHENOPE',
          style: TextStyle(
            color: _ColoriTessera.testo,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.5,
          ),
        ),
      ],
    );
  }
}

class _IdentitaTitolare extends StatelessWidget {
  final String nomeCompleto;
  final String tipoTessera;

  const _IdentitaTitolare({
    required this.nomeCompleto,
    required this.tipoTessera,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _FotoTitolare(diametro: 78),
        const SizedBox(height: 10),
        Text(
          nomeCompleto,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _ColoriTessera.testo,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tipoTessera.toUpperCase(),
          style: const TextStyle(
            color: _ColoriTessera.etichetta,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}

class _FotoTitolare extends StatelessWidget {
  final double diametro;

  const _FotoTitolare({required this.diametro});

  @override
  Widget build(BuildContext context) {
    final percorsoFoto = Provider.of<AuthProvider>(context).profileImage;

    ImageProvider sorgente;
    if (percorsoFoto == null || percorsoFoto.trim().isEmpty) {
      sorgente = const AssetImage('assets/user_profile_default.jpg');
    } else if (kIsWeb) {
      sorgente = NetworkImage(percorsoFoto);
    } else {
      sorgente = FileImage(File(percorsoFoto));
    }

    return Container(
      width: diametro,
      height: diametro,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _ColoriTessera.oro, width: 2.5),
        image: DecorationImage(image: sorgente, fit: BoxFit.cover),
      ),
    );
  }
}

class _VoceTessera {
  final String etichetta;
  final String valore;

  const _VoceTessera(this.etichetta, this.valore);
}

class _DatiTessera extends StatelessWidget {
  final List<_VoceTessera> colonnaSinistra;
  final List<_VoceTessera> colonnaDestra;

  const _DatiTessera({
    required this.colonnaSinistra,
    required this.colonnaDestra,
  });

  @override
  Widget build(BuildContext context) {
    final numeroRighe = colonnaSinistra.length > colonnaDestra.length
        ? colonnaSinistra.length
        : colonnaDestra.length;

    return Container(
      constraints: const BoxConstraints(maxWidth: 370),
      margin: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        children: [
          Container(height: 1, color: _ColoriTessera.divisore),
          const SizedBox(height: 12),
          // Ogni riga accoppia il campo di sinistra e quello di destra in
          // un unico Row: cosi' restano alla stessa altezza anche quando
          // uno dei due testi va a capo su due righe (es. corso di studio
          // lungo), invece di sfasare tutte le righe sotto.
          for (var indice = 0; indice < numeroRighe; indice++)
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _campo(
                      indice < colonnaSinistra.length
                          ? colonnaSinistra[indice]
                          : null,
                      aDestra: false,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: _campo(
                      indice < colonnaDestra.length
                          ? colonnaDestra[indice]
                          : null,
                      aDestra: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _campo(_VoceTessera? voce, {required bool aDestra}) {
    if (voce == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment:
          aDestra ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          voce.etichetta.toUpperCase(),
          textAlign: aDestra ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            color: _ColoriTessera.etichetta,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          voce.valore,
          textAlign: aDestra ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            color: _ColoriTessera.testoSecondario,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SedeAteneo extends StatelessWidget {
  const _SedeAteneo();

  // Proporzioni del file sede_cdn_tessera.png (2069 x 1337 px):
  // larghezza divisa altezza. Serve per calcolare l'altezza esatta e
  // non deformare mai il disegno.
  static const double _rapporto = 2069 / 1337;

  // L'immagine viene disegnata piu' larga dello spazio disponibile e
  // sborda in parti uguali sui due lati. Cosi' i palazzi superano
  // sempre i bordi laterali e non resta la striscia di sfondo blu a
  // destra, nemmeno quando il dispositivo arrotonda le misure.
  // Lo Stack che contiene il widget ritaglia da solo cio' che esce.
  static const double _sovrabbondanza = 1.05;

  @override
  Widget build(BuildContext context) {
    // La foto e' gia' ritagliata a livello di file: il cielo in eccesso
    // e' stato tolto e i palazzi arrivano ai bordi dell'immagine.
    // L'ancoraggio verticale resta in basso (Positioned bottom: 0), per
    // cui la base dei palazzi appoggia sul bordo inferiore.
    //
    // Image.asset non e' un costruttore const, quindi anche il widget
    // che lo racchiude non puo' essere dichiarato const.
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, vincoli) {
          final double larghezza = vincoli.maxWidth * _sovrabbondanza;
          final double altezza = larghezza / _rapporto;

          return SizedBox(
            height: altezza,
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minWidth: larghezza,
              maxWidth: larghezza,
              minHeight: altezza,
              maxHeight: altezza,
              child: Image.asset(
                'assets/university/sede_cdn_tessera.png',
                width: larghezza,
                height: altezza,
                // Le misure rispettano gia' le proporzioni del file,
                // quindi fill non introduce alcuno stiramento.
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
          );
        },
      ),
    );
  }
}
