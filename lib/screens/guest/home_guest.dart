// lib/screens/guest/home_guest.dart
//
// Pagina "Servizi universitari" (area ospite).
//


import 'dart:async';

import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

// ---------------------------------------------------------------------------
// COLORI DELLA PAGINA
// ---------------------------------------------------------------------------
class _Colori {
  static const Color blu = Color(0xFF0A3D7A);
  static const Color bluNotte = Color(0xFF0A1D36);
  static const Color testo = Color(0xFF16202E); 
  static const Color testoSecondario = Color(0xFF5B6B7E);
  static const Color bordo = Color(0xFFE6ECF2); 
  static const Color divisore = Color(0xFFEEF2F6); 
  static const Color oroCentenario = Color(0xFFE9C258); 
}

// ---------------------------------------------------------------------------
// DATI DI UNA SEDE UNIVERSITARIA
// ---------------------------------------------------------------------------
class _Sede {
  final String nome; // nome della sede
  final String indirizzo; // indirizzo completo
  final String descrizione; // storia/descrizione della sede
  final List<String> foto; // percorsi delle foto negli assets
  final String urlMaps; // link per aprire Google Maps

  const _Sede({
    required this.nome,
    required this.indirizzo,
    required this.descrizione,
    required this.foto,
    required this.urlMaps,
  });
}

// Apre un link esterno (Maps, social, telefono, sito web).
Future<void> _apriLink(String url) async {
  final uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

// ---------------------------------------------------------------------------
// PAGINA PRINCIPALE
// ---------------------------------------------------------------------------
class HomeGuestPage extends StatefulWidget {
  const HomeGuestPage({super.key});

  @override
  State<HomeGuestPage> createState() => _HomeGuestPageState();
}

class _HomeGuestPageState extends State<HomeGuestPage> {
  bool storiaAperta = false; // true = storia mostrata per intero

  // Costruisce l'elenco delle 6 sedi
  List<_Sede> _sedi(BuildContext context) {
    final trad = AppLocalizations.of(context);
    return [
      _Sede(
        nome: 'Palazzo Pakanowski',
        indirizzo: 'Via Generale Parisi, 13 - 80132 Napoli',
        // Descrizione fissa in italiano: la voce non è presente nei file
        // di traduzione e la scheda deve essere sempre completa.
        descrizione:
            "Palazzo Pakanowski si affaccia su Via Generale Parisi, sulla collina di Pizzofalcone, a pochi passi da Piazza del Plebiscito e dal lungomare di Napoli. L'elegante edificio storico ospita i corsi e i dipartimenti dell'area economico-aziendale e giuridica dell'Ateneo, con aule, biblioteca e uffici dedicati agli studenti. La posizione nel cuore della città lo rende facilmente raggiungibile con i mezzi pubblici e la funicolare.",
        foto: const [
          'assets/university/uni_monte.jpg',
          'assets/university/caroselloSedi/SedePaca1.jpg',
          'assets/university/caroselloSedi/SedePaca2.jpg',
          'assets/university/caroselloSedi/SedePaca4.jpg',
        ],
        urlMaps:
            'https://www.google.com/maps/search/?api=1&query=Via+Generale+Parisi+13+Napoli',
      ),
      _Sede(
        nome: 'Centro Direzionale',
        indirizzo: 'Centro Direzionale, Isola C4 - 80143 Napoli',
        descrizione: trad.translate('centro_direzionale'),
        foto: const [
          'assets/university/caroselloSedi/SedeCD0.jpg',
          'assets/university/caroselloSedi/SedeCD6.jpg',
          'assets/university/caroselloSedi/SedeCD8.jpg',
        ],
        urlMaps:
            'https://www.google.com/maps/search/?api=1&query=Centro+Direzionale+Isola+C4+Napoli',
      ),
      _Sede(
        nome: 'Sede Centrale',
        indirizzo: 'Via Amm. Ferdinando Acton, 38 - 80133 Napoli',
        descrizione: trad.translate('sede_centrale'),
        foto: const [
          'assets/university/caroselloSedi/SedeC1.jpg',
          'assets/university/caroselloSedi/SedeC2.jpg',
          'assets/university/caroselloSedi/SedeC3.jpg',
        ],
        urlMaps:
            'https://www.google.com/maps/search/?api=1&query=Via+Ammiraglio+Ferdinando+Acton+38+Napoli',
      ),
      _Sede(
        nome: "Villa Doria d'Angri",
        indirizzo: 'Via Francesco Petrarca, 80 - 80123 Napoli',
        descrizione: trad.translate('villa_doria'),
        foto: const [
          'assets/university/caroselloSedi/SedeVDA0.jpg',
          'assets/university/caroselloSedi/SedeVDA1.jpg',
          'assets/university/caroselloSedi/SedeVDA4.jpg',
        ],
        urlMaps:
            'https://www.google.com/maps/search/?api=1&query=Villa+Doria+d%27Angri+Via+Petrarca+80+Napoli',
      ),
      const _Sede(
        nome: 'Via Medina',
        indirizzo: 'Via Medina, 40 - 80133 Napoli',

        descrizione:
            "La sede di Via Medina si trova nel cuore del centro storico di Napoli, a pochi passi dal Maschio Angioino. Ospita aule, laboratori e uffici dell'Ateneo ed è raggiungibile con la Linea 1, fermata Municipio.",
        foto: [
          'assets/university/caroselloSedi/SedeMed0.jpg',
          'assets/university/caroselloSedi/SedeMed1.jpg',
        ],
        urlMaps:
            'https://www.google.com/maps/search/?api=1&query=Via+Medina+40+Napoli',
      ),
      _Sede(
        nome: 'Nola',
        indirizzo: 'Via Guglielmo Pepe - 80035 Nola (NA)',
        // Descrizione fissa in italiano, più ricca della voce tradotta:
        // la scheda della sede deve risultare piena e curata.
        descrizione:
            "Il campus di Nola ospita i corsi di laurea triennale in “Economia & Management”, “Ingegneria e Scienze Informatiche per la Cybersecurity” e “Scienze Motorie”, oltre al corso di laurea magistrale a ciclo unico in “Giurisprudenza”. La sede, moderna e funzionale, avvicina l'offerta formativa dell'Ateneo agli studenti dell'area nolana e dell'entroterra campano, con aule attrezzate e spazi dedicati allo studio.",
        foto: const ['assets/university/uni_nola.jpeg'],
        urlMaps:
            'https://www.google.com/maps/search/?api=1&query=Via+Guglielmo+Pepe+Nola',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sedi = _sedi(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _copertinaConCarta(context),
            _titoloSezione('LE SEDI', 'I nostri campus'),
            _grigliaSedi(sedi),
            _contatti(context),
            _piedePagina(),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // COPERTINA: foto con velo blu, bottone Indietro e carta bianca sovrapposta
  // -------------------------------------------------------------------------
  Widget _copertinaConCarta(BuildContext context) {
    return Stack(
      children: [
        // Foto di copertina (Villa Doria d'Angri) con velo blu scuro
        Container(
          height: 230,
          width: double.infinity,
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/university/caroselloSedi/SedeVDA3.jpg'),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _Colori.bluNotte.withOpacity(0.15),
                  _Colori.bluNotte.withOpacity(0.45),
                ],
              ),
            ),
          ),
        ),
        // Bottone "Indietro": riporta alla schermata di accesso
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: _bottoneIndietro(context),
          ),
        ),
        // Carta bianca che risale sopra la foto
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 186, 20, 0),
          child: _cartaAteneo(context),
        ),
      ],
    );
  }

  // Riporta alla schermata di accesso: se il login è ancora nella pila di
  // navigazione si torna indietro normalmente, altrimenti la pila viene
  // ricostruita partendo dal login.
  void _tornaAlLogin(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushNamedAndRemoveUntil('/loginPage', (route) => false);
    }
  }

  // Bottone circolare bianco con freccia blu e ombra morbida: ben visibile
  // sopra la fotografia di copertina, nello stile dei pulsanti "indietro"
  // delle app native.
  Widget _bottoneIndietro(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.45),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _tornaAlLogin(context),
        child: const SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            Icons.arrow_back_ios_new,
            color: _Colori.blu,
            size: 18,
          ),
        ),
      ),
    );
  }

  // Carta bianca: logo, nome dell'Ateneo, filo oro, storia e numeri
  Widget _cartaAteneo(BuildContext context) {
    final storia = AppLocalizations.of(context).translate('our_history');
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // Base bianca con leggera sfumatura azzurra e bordo perlato: la
        // carta ha profondità e non risulta piatta sul fondo della pagina.
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFEDF4FB)],
        ),
        border: Border.all(color: const Color(0xFFD9E4F0)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0D1C30),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Sigillo dell'Ateneo in filigrana nell'angolo in alto a destra:
            // richiamo istituzionale molto tenue, non disturba la lettura.
            Positioned(
              top: -16,
              right: -20,
              child: Opacity(
                opacity: 0.05,
                child:
                    Image.asset('assets/logo.png', width: 132, height: 132),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          // Logo + nome dell'Ateneo
          Row(
            children: [
              Image.asset('assets/logo.png', width: 52, height: 52),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Università degli Studi di Napoli "Parthenope"',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: _Colori.testo,
                        height: 1.3,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Ateneo pubblico · dal 1919',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _Colori.testoSecondario,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Filo oro del centenario (unico tocco di giallo della pagina)
          Container(
            margin: const EdgeInsets.only(top: 14),
            width: 44,
            height: 3,
            decoration: BoxDecoration(
              color: _Colori.oroCentenario,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          // Storia dell'Ateneo (chiusa: 5 righe, aperta: testo intero)
          Text(
            storia,
            maxLines: storiaAperta ? null : 5,
            overflow:
                storiaAperta ? TextOverflow.visible : TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              color: _Colori.testoSecondario,
              height: 1.6,
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => storiaAperta = !storiaAperta),
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                storiaAperta ? 'Mostra meno' : 'Leggi di più',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _Colori.blu,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _datiAteneo(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Riquadro con i numeri essenziali dell'Ateneo
  Widget _datiAteneo() {
    return Container(
      decoration: BoxDecoration(
        // Fondo bianco pieno: i numeri risaltano sulla sfumatura della carta
        color: Colors.white,
        border: Border.all(color: _Colori.bordo),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _dato('1919', 'Anno di fondazione'),
            Container(width: 1, color: _Colori.bordo),
            _dato('100+', 'Anni di storia'),
            Container(width: 1, color: _Colori.bordo),
            _dato('6', 'Sedi'),
          ],
        ),
      ),
    );
  }

  Widget _dato(String valore, String etichetta) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            Text(
              valore,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _Colori.blu,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              etichetta,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: _Colori.testoSecondario,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // TITOLI DI SEZIONE (occhiello blu + titolo)
  // -------------------------------------------------------------------------
  // Titolo centrato nella pagina, con il nome della sezione tra due
  // filetti oro del centenario: stile da rivista istituzionale.
  Widget _titoloSezione(String occhiello, String titolo) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          Text(
            occhiello,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: _Colori.blu,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _filettoOro(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  titolo,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: _Colori.testo,
                  ),
                ),
              ),
              _filettoOro(),
            ],
          ),
        ],
      ),
    );
  }

  // Filetto decorativo oro usato ai lati dei titoli di sezione
  Widget _filettoOro() {
    return Container(
      width: 26,
      height: 2,
      decoration: BoxDecoration(
        color: _Colori.oroCentenario,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // GRIGLIA DELLE SEDI (2 colonne)
  // -------------------------------------------------------------------------
  Widget _grigliaSedi(List<_Sede> sedi) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: GridView.builder(
        shrinkWrap: true, // la griglia vive dentro lo scroll della pagina
        physics: const NeverScrollableScrollPhysics(),
        itemCount: sedi.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          // Altezza di ogni scheda: 104 di fotografia più la parte dei
          // testi, dimensionata al minimo necessario per nome, indirizzo
          // e collegamento Maps. Segue la dimensione carattere del
          // telefono: con caratteri ingranditi la scheda si allunga.
          mainAxisExtent:
              104 + 90 * MediaQuery.textScalerOf(context).scale(1),
        ),
        itemBuilder: (context, i) => _schedaGriglia(sedi[i]),
      ),
    );
  }

  Widget _schedaGriglia(_Sede sede) {
    return GestureDetector(
      onTap: () => _apriScheda(sede), // apre la scheda completa
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              sede.foto.first,
              height: 104,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            sede.nome,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _Colori.testo,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            sede.indirizzo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: _Colori.testoSecondario,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 5),
          // Link diretto a Google Maps (non apre la scheda)
          GestureDetector(
            onTap: () => _apriLink(sede.urlMaps),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.place_outlined, size: 13, color: _Colori.blu),
                SizedBox(width: 3),
                Text(
                  'Maps',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _Colori.blu,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Apre la scheda della sede come pannello dal basso
  void _apriScheda(_Sede sede) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SchedaSede(sede: sede),
    );
  }

  // -------------------------------------------------------------------------
  // CONTATTI (icone vettoriali)
  // -------------------------------------------------------------------------
  Widget _contatti(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CONTATTI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: _Colori.blu,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "L'Ateneo è a tua disposizione",
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: _Colori.testo,
            ),
          ),
          const SizedBox(height: 4),
          _rigaContatto(
            icona: Icons.phone_outlined,
            testo: '+39 081 1234567',
            url: 'tel:+390811234567',
          ),
          _divisore(),
          _rigaContatto(
            icona: Icons.place_outlined,
            testo: 'Via Amm. F. Acton, 38 - 80133 Napoli',
            url:
                'https://www.google.com/maps/search/?api=1&query=Via+Ammiraglio+Ferdinando+Acton+38+Napoli',
          ),
          _divisore(),
          _rigaContatto(
            icona: Icons.language,
            testo: 'www.uniparthenope.it',
            url: 'https://www.uniparthenope.it/',
          ),
          _divisore(),
          _rigaContatto(
            icona: Icons.description_outlined,
            testo: 'P.IVA 01877320638 · C.F. 80018240632',
          ),
          const SizedBox(height: 14),
          // Canali social ufficiali
          Row(
            children: [
              _cerchioSocial(
                FontAwesomeIcons.facebookF,
                'https://www.facebook.com/Parthenope/?locale=it_IT',
              ),
              _cerchioSocial(
                FontAwesomeIcons.instagram,
                'https://www.instagram.com/uniparthenope/',
              ),
              _cerchioSocial(
                FontAwesomeIcons.linkedinIn,
                "https://www.linkedin.com/school/universit%C3%A0-degli-studi-di-napoli-'parthenope'/",
              ),
              _cerchioSocial(
                FontAwesomeIcons.globe,
                'https://www.uniparthenope.it/',
              ),
              _cerchioSocial(
                FontAwesomeIcons.youtube,
                'https://www.youtube.com/channel/UCNBZALzU97MuIKSMS_gnO6A',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Riga di contatto: se ha un link diventa toccabile
  Widget _rigaContatto({
    required IconData icona,
    required String testo,
    String? url,
  }) {
    final riga = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.5),
      child: Row(
        children: [
          Icon(icona, size: 18, color: _Colori.blu),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              testo,
              style: TextStyle(
                fontSize: 13,
                color: url != null ? _Colori.blu : _Colori.testoSecondario,
                fontWeight: url != null ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
    if (url == null) return riga;
    return GestureDetector(onTap: () => _apriLink(url), child: riga);
  }

  Widget _divisore() {
    return const Divider(height: 1, thickness: 1, color: _Colori.divisore);
  }

  // Icona social rotonda con bordo sottile
  Widget _cerchioSocial(FaIconData icona, String url) {
    return GestureDetector(
      onTap: () => _apriLink(url),
      child: Container(
        width: 42,
        height: 42,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFD8E1EA)),
        ),
        child: Center(child: FaIcon(icona, size: 17, color: _Colori.blu)),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // PIEDE DI PAGINA BLU
  // -------------------------------------------------------------------------
  Widget _piedePagina() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      color: _Colori.blu,
      child: Column(
        children: [
          // Logo bianco dell'Ateneo in PNG, appoggiato direttamente sul blu
          Image.asset('assets/logoWhite.png', width: 42, height: 42),
          const SizedBox(height: 6),
          const Text(
            'Università degli Studi di Napoli "Parthenope"',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'app@Uniparthenope',
            style: TextStyle(
              fontSize: 10.5,
              color: Colors.white.withOpacity(0.65),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SCHEDA SEDE: pannello dal basso con carosello foto, descrizione e Maps
// ---------------------------------------------------------------------------
class _SchedaSede extends StatefulWidget {
  final _Sede sede;

  const _SchedaSede({required this.sede});

  @override
  State<_SchedaSede> createState() => _SchedaSedeState();
}

class _SchedaSedeState extends State<_SchedaSede> {
  final PageController _controllerFoto = PageController();
  Timer? _timerFoto; // cambia foto da solo
  int _fotoAttuale = 0;

  @override
  void initState() {
    super.initState();
    // Avvia il carosello automatico solo se c'è più di una foto
    if (widget.sede.foto.length > 1) {
      _timerFoto = Timer.periodic(const Duration(seconds: 4), (_) {
        final prossima = (_fotoAttuale + 1) % widget.sede.foto.length;
        _controllerFoto.animateToPage(
          prossima,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _timerFoto?.cancel();
    _controllerFoto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sede = widget.sede;
    return Container(
      // Il pannello si adatta al contenuto della sede: con descrizioni
      // brevi resta compatto, senza fasce bianche vuote in fondo; il
      // limite massimo evita che copra l'intera schermata.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ----- Carosello foto -----
          SizedBox(
            height: 220,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(22)),
                  child: PageView.builder(
                    controller: _controllerFoto,
                    itemCount: sede.foto.length,
                    onPageChanged: (i) => setState(() => _fotoAttuale = i),
                    itemBuilder: (_, i) => Image.asset(
                      sede.foto[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                ),
                // Bottone chiudi
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.92),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: _Colori.testo,
                      ),
                    ),
                  ),
                ),
                // Pallini indicatori
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < sede.foto.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin:
                              const EdgeInsets.symmetric(horizontal: 2.5),
                          width: i == _fotoAttuale ? 16 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _fotoAttuale
                                ? Colors.white
                                : Colors.white.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // ----- Corpo scorrevole -----
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sede.nome,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: _Colori.testo,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    sede.descrizione,
                    style: const TextStyle(
                      fontSize: 13,
                      color: _Colori.testoSecondario,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Indirizzo completo
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 17,
                        color: _Colori.blu,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          sede.indirizzo,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: _Colori.testo,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Bottone che apre Google Maps sulla sede
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _apriLink(sede.urlMaps),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _Colori.blu,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text(
                        'Apri in Google Maps',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
}
