import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../model/studentService/reservation_data.dart';
import '../../model/studentService/student_career_data.dart';
import '../../provider/auth_provider.dart';
import '../../provider/exam_provider.dart';
import '../../utilityFunctions/student_utils_function.dart';

part 'student_home_dashboard/sezioni_home.dart';
part 'student_home_dashboard/azioni_rapide.dart';

/// Raccoglie i colori usati dalla Home studente.
/// I valori arrivano dal mockup approvato: blu istituzionale per
/// l'intestazione, grigi neutri per testi e bordi, verde per gli stati ok.
class PaletteHomeStudente {
  static const Color blu = Color(0xFF0B4F8A);
  static const Color bluScuro = Color(0xFF083A66);
  static const Color bluTenue = Color(0xFFEAF1F8);
  static const Color bluTenue2 = Color(0xFFDDE9F5);
  static const Color testo = Color(0xFF101828);
  static const Color secondario = Color(0xFF667085);
  static const Color attenuato = Color(0xFF98A2B3);
  static const Color linea = Color(0xFFE4E7EC);
  static const Color superficie = Color(0xFFF7F8FA);
  static const Color verde = Color(0xFF158A50);
}

const List<String> _mesi = <String>[
  'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno',
  'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre',
];

/// Rende leggibili le stringhe che Esse3 restituisce tutte in maiuscolo
/// (es. "ROSSI MARIO" diventa "Rossi Mario").
String _capitalizza(String testo) => testo
    .trim()
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .where((parola) => parola.isNotEmpty)
    .map((parola) => parola[0].toUpperCase() + parola.substring(1))
    .join(' ');

/// Formatta un numero senza decimali inutili (18.0 -> "18", 27.4 -> "27.4").
String _numero(double? valore) {
  if (valore == null) return '—';
  return valore == valore.roundToDouble()
      ? valore.toStringAsFixed(0)
      : valore.toStringAsFixed(1);
}

/// Interpreta le date del backend accettando sia il formato ISO
/// (yyyy-MM-dd) sia quello italiano (dd/MM/yyyy).
DateTime? _leggiData(String? valore) {
  if (valore == null || valore.trim().isEmpty) return null;
  final testo = valore.trim();
  final iso = DateTime.tryParse(testo.replaceAll('/', '-'));
  if (iso != null) return iso;
  final parti = testo.split(RegExp(r'[/\-]'));
  if (parti.length < 3) return null;
  final primo = int.tryParse(parti[0]);
  final secondo = int.tryParse(parti[1]);
  final terzo = int.tryParse(parti[2].split(RegExp(r'[ T]')).first);
  if (primo == null || secondo == null || terzo == null) return null;
  if (primo > 1900) return DateTime(primo, secondo, terzo);
  if (terzo > 1900) return DateTime(terzo, secondo, primo);
  return null;
}

/// Ricava l'anno accademico corrente nel formato "2025/26".
/// Per convenzione l'anno accademico parte da settembre.
String _annoAccademicoCorrente() {
  final adesso = DateTime.now();
  final inizio = adesso.month >= 9 ? adesso.year : adesso.year - 1;
  final fine = (inizio + 1) % 100;
  return '$inizio/${fine.toString().padLeft(2, '0')}';
}

/// Converte l'anno di corso in numero romano ("3" -> "III"),
/// come mostrato nella card del percorso accademico.
String _annoRomano(String? anno) {
  const romani = <String, String>{
    '1': 'I', '2': 'II', '3': 'III', '4': 'IV', '5': 'V', '6': 'VI',
  };
  final valore = anno?.trim() ?? '';
  if (valore.isEmpty) return '—';
  return romani[valore] ?? valore;
}

/// Home dello studente: intestazione blu con il profilo, card con i dati
/// di carriera, percorso accademico, prossimo appello e accesso rapido.
///
/// La schermata e' pensata per stare tutta nel display, senza scorrimento
/// verticale: le sezioni sono compatte e la navbar resta sempre visibile.
class StudentHomeDashboard extends StatelessWidget {
  final String firstName;
  final String lastName;
  final String? annoCorso;
  final String? nomeCorso;
  final String? matricola;
  final String? statoCarriera;
  final String? profileImage;
  final VoidCallback onProfileTap;

  const StudentHomeDashboard({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.annoCorso,
    required this.nomeCorso,
    required this.matricola,
    required this.statoCarriera,
    required this.profileImage,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    // Le statistiche arrivano dal provider e si aggiornano da sole
    // quando i caricamenti in background terminano.
    final esami = context.watch<ExamDataProvider>();

    return ColoredBox(
      color: PaletteHomeStudente.superficie,
      child: Column(
        children: [
          _IntestazioneProfilo(
            nome: firstName,
            cognome: lastName,
            corso: nomeCorso,
            anno: annoCorso,
            immagine: profileImage,
            onTap: onProfileTap,
          ),
          Expanded(
            // Lo scorrimento e' volutamente disattivato: il layout sta tutto
            // nello schermo. Lo scroll view serve solo come rete di sicurezza
            // per evitare errori di overflow sui display piu' piccoli.
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              clipBehavior: Clip.none,
              // La traslazione verso l'alto fa "galleggiare" la card dei dati
              // di carriera sul bordo inferiore dell'intestazione blu.
              child: Transform.translate(
                offset: const Offset(0, -28),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Column(
                    children: [
                      _CardDatiCarriera(
                        matricola: matricola?.trim().isNotEmpty == true
                            ? matricola!.trim()
                            : '—',
                        annoAccademico: _annoAccademicoCorrente(),
                        stato: statoCarriera?.trim().isNotEmpty == true
                            ? _capitalizza(statoCarriera!)
                            : '—',
                      ),
                      const SizedBox(height: 20),
                      _PercorsoAccademico(
                        totale: esami.totalExamStudent,
                        media: esami.weightedAverageStatsStudent,
                        annoCorso: annoCorso,
                      ),
                      const SizedBox(height: 16),
                      _ProssimoAppello(
                        prenotazioni: esami.allReservationInfo,
                        inCaricamento: esami.allReservationInfo == null,
                      ),
                      const SizedBox(height: 16),
                      const _AzioniRapide(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Intestazione blu con foto profilo, saluto, nome e corso di studi.
class _IntestazioneProfilo extends StatelessWidget {
  final String nome;
  final String cognome;
  final String? corso;
  final String? anno;
  final String? immagine;
  final VoidCallback onTap;

  const _IntestazioneProfilo({
    required this.nome,
    required this.cognome,
    required this.corso,
    required this.anno,
    required this.immagine,
    required this.onTap,
  });

  /// Saluto in base all'ora del giorno.
  String get _saluto {
    final ora = DateTime.now().hour;
    if (ora < 12) return 'Buongiorno';
    if (ora < 18) return 'Buon pomeriggio';
    return 'Buonasera';
  }

  @override
  Widget build(BuildContext context) {
    final nomeCompleto = _capitalizza('$nome $cognome');
    final corsoPulito = corso?.trim() ?? '';
    final annoPulito = anno?.trim() ?? '';

    return Container(
      width: double.infinity,
      // Il padding inferiore lascia lo spazio su cui si appoggia la card
      // dei dati di carriera (che risale di 28 punti).
      padding: EdgeInsets.fromLTRB(
        20, MediaQuery.paddingOf(context).top + 22, 20, 46,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [PaletteHomeStudente.blu, PaletteHomeStudente.bluScuro],
        ),
      ),
      child: Column(
        children: [
          _FotoProfilo(
            nome: nome,
            cognome: cognome,
            immagine: immagine,
            onTap: onTap,
          ),
          const SizedBox(height: 12),
          Text(
            '$_saluto,',
            style: const TextStyle(
              color: Color(0xBFFFFFFF),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: .2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            nomeCompleto.isEmpty ? 'Studente' : nomeCompleto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              if (corsoPulito.isNotEmpty)
                _ChipIntestazione(testo: corsoPulito.toUpperCase()),
              if (annoPulito.isNotEmpty)
                _ChipIntestazione(testo: '$annoPulito° ANNO'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Etichetta compatta usata nell'intestazione (corso e anno di corso).
class _ChipIntestazione extends StatelessWidget {
  final String testo;

  const _ChipIntestazione({required this.testo});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 230),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x24FFFFFF),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        testo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: .3,
        ),
      ),
    );
  }
}

/// Foto profilo con doppio anello chiaro; se l'immagine non e' disponibile
/// mostra le iniziali dello studente. Il tocco apre il profilo personale.
class _FotoProfilo extends StatelessWidget {
  final String nome;
  final String cognome;
  final String? immagine;
  final VoidCallback onTap;

  const _FotoProfilo({
    required this.nome,
    required this.cognome,
    required this.immagine,
    required this.onTap,
  });

  ImageProvider<Object>? _provider() {
    final valore = immagine?.trim();
    if (valore == null || valore.isEmpty) return null;
    if (kIsWeb || valore.startsWith('http')) return NetworkImage(valore);
    return FileImage(File(valore));
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider();
    final iniziali = <String>[
      if (nome.trim().isNotEmpty) nome.trim()[0],
      if (cognome.trim().isNotEmpty) cognome.trim()[0],
    ].join().toUpperCase();

    return Semantics(
      button: true,
      label: 'Apri il profilo personale',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            key: const Key('foto-profilo-home'),
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x59FFFFFF), width: 2),
              // Anello esterno molto tenue, come nel mockup.
              boxShadow: const [
                BoxShadow(color: Color(0x14FFFFFF), spreadRadius: 4),
              ],
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: PaletteHomeStudente.bluScuro,
                image: provider == null
                    ? null
                    : DecorationImage(image: provider, fit: BoxFit.cover),
              ),
              child: provider == null
                  ? Center(
                      child: Text(
                        iniziali.isEmpty ? '—' : iniziali,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Card bianca "galleggiante" con matricola, anno accademico e stato
/// della carriera, divisi in tre colonne.
class _CardDatiCarriera extends StatelessWidget {
  final String matricola;
  final String annoAccademico;
  final String stato;

  const _CardDatiCarriera({
    required this.matricola,
    required this.annoAccademico,
    required this.stato,
  });

  /// Lo stato usa il verde solo quando la carriera risulta attiva.
  Color get _coloreStato {
    final testo = stato.toLowerCase();
    if (testo.contains('attiv') || testo.contains('corso')) {
      return PaletteHomeStudente.verde;
    }
    return PaletteHomeStudente.testo;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24083A66),
            blurRadius: 40,
            offset: Offset(0, 18),
          ),
          BoxShadow(
            color: Color(0x0D083A66),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _VoceDatoCarriera(
                etichetta: 'MATRICOLA',
                valore: matricola,
              ),
            ),
            Container(width: 1, color: PaletteHomeStudente.linea),
            Expanded(
              child: _VoceDatoCarriera(
                etichetta: 'ANNO ACC.',
                valore: annoAccademico,
              ),
            ),
            Container(width: 1, color: PaletteHomeStudente.linea),
            Expanded(
              child: _VoceDatoCarriera(
                etichetta: 'STATO',
                valore: stato,
                coloreValore: _coloreStato,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Singola colonna della card dati carriera: etichetta sopra, valore sotto.
class _VoceDatoCarriera extends StatelessWidget {
  final String etichetta;
  final String valore;
  final Color? coloreValore;

  const _VoceDatoCarriera({
    required this.etichetta,
    required this.valore,
    this.coloreValore,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          etichetta,
          style: const TextStyle(
            color: PaletteHomeStudente.attenuato,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: .3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valore,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: coloreValore ?? PaletteHomeStudente.testo,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Titolo di sezione con eventuale azione sulla destra (es. "Apri libretto").
class _TitoloSezione extends StatelessWidget {
  final String titolo;
  final String? azione;
  final IconData? iconaAzione;
  final VoidCallback? onTap;

  const _TitoloSezione(
    this.titolo, {
    this.azione,
    this.iconaAzione,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            titolo,
            style: const TextStyle(
              color: PaletteHomeStudente.testo,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: -.1,
            ),
          ),
        ),
        if (azione != null)
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: PaletteHomeStudente.blu,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (iconaAzione != null) ...[
                  Icon(iconaAzione, size: 12),
                  const SizedBox(width: 4),
                ],
                Text(
                  azione!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
