import 'dart:async';

import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/model/studentService/student_career_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/exam_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_shell.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Blu della home dello studente. Vive qui e non in `AppColors` perche'
/// riguarda solo questa schermata: le altre continuano a usare la palette
/// generale dell'app.
const Color kHomeBlue = Color(0xFF2A4C6F);

/// Home fedele alla schermata "Home" del prototipo HTML:
/// hero con skyline + glow, dock con `.id-strip`, `.qa` a 4 colonne,
/// `.prog` con anello CFU, `.next-card` e grafico `.chart` degli ultimi voti.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    context.read<BottomNavBarProvider>().updateIndex(0);
    final auth = context.read<AuthProvider>().authenticatedUser;
    if (auth == null) return;
    final user = auth.user;
    // Anagrafica e statistiche NON bloccano piu' la prima comparsa della
    // home: sono gia' state caricate subito dopo l'accesso (vedi
    // AuthUtilsFunction.authUser), quindi qui servono solo ad aggiornarle e
    // possono correre in background. Prima l'`await` su anagrafeUser teneva
    // la home ferma anche quando i dati c'erano gia'.
    unawaited(StudentUtils.anagrafeUser(context, user));
    unawaited(AuthUtilsFunction.userImg(context));
    unawaited(StudentUtils.fetchDataAndUpdateStats(context, user));
    unawaited(StudentUtils.allCourseStudent(context, user));
    unawaited(StudentUtils.allReservationStudent(context, user));
    unawaited(StudentUtils.taxesStudent(context, user));
    // Appelli precaricati subito dopo l'autenticazione: il service li richiede
    // in parallelo a blocchi di 3 insegnamenti.
    unawaited(CheckExamUtils.allAppelliStudent(context, user));
  }

  String _greeting(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hour = DateTime.now().hour;
    if (hour < 13) return t.translate('home_greeting_morning');
    if (hour < 18) return t.translate('home_greeting_afternoon');
    return t.translate('home_greeting_evening');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final exams = context.watch<ExamDataProvider>();
    final user = auth.authenticatedUser?.user;
    if (user == null) return const StudentFrame(child: StudentLoading());

    final career = auth.selectedCareer ?? const <String, dynamic>{};
    final detail = career['dettaglioTratto'] as Map<String, dynamic>?;
    final stats = exams.totalExamStudent;
    final avg = exams.weightedAverageStatsStudent;
    final avgAri = exams.aritmeticAverageStatsStudent;
    final grades = exams.allExamStudent ?? <ExamData>[];
    final reservations = exams.allReservationInfo ?? <ReservationInfo>[];

    // "Superato" e' l'esito 'S' dell'API, non semplicemente avere un voto:
    // le idoneita' sono superate ma non hanno un voto numerico. Filtrare
    // solo su voto != null le faceva contare come "da sostenere" pur
    // essendo gia' passate (bug segnalato: 11 esami fatti ma "7 superati").
    final tuttiSuperati = grades
        .where((e) => (e.status.esito ?? '').toUpperCase() == 'S')
        .toList();
    final cfu = stats?.cfuPar ??
        tuttiSuperati.fold<double>(0, (sum, e) => sum + (e.cfu ?? 0));
    final totaleGrezzo =
        stats?.cfuTot ?? ((detail?['durataAnni'] == 2) ? 120 : 180);
    // Fix: se i CFU ottenuti superano il totale dichiarato (dati non
    // ancora aggiornati sul lato Esse3), il totale sale ad allinearsi,
    // invece di mostrare una percentuale/frazione senza senso (es. "130 su
    // 108 CFU"). Così funzionava già prima.
    final total = cfu > totaleGrezzo ? cfu : totaleGrezzo;
    final pct = total > 0 ? (cfu / total).clamp(0.0, 1.0).toDouble() : 0.0;
    // Esami realmente superati e realmente mancanti: il totale arriva dal
    // piano di studi (allCourseStudent) e, se assente, dalle statistiche.
    final piano = exams.allCourseStudent ?? const <CourseInfo>[];
    final superati = tuttiSuperati.length;

    // Fix: su una carriera conclusa (laurea già conseguita) il confronto
    // per nome tra piano di studi ed esami superati può risultare
    // incompleto (equipollenze, piani cambiati nel tempo, ecc.) e segnare
    // esami "da sostenere" che in realtà non ci sono più: la carriera non
    // attiva non può avere nulla da sostenere, per definizione.
    final statoCareer = (career['staStuDes'] ?? '').toString().toLowerCase();
    final carrieraAttiva = statoCareer.isEmpty || statoCareer.contains('attiv');

    // Confronto per nome normalizzato tra piano di studi ed esami superati:
    // cosi' "da sostenere" contiene solo gli esami realmente mancanti.
    String chiave(String? valore) =>
        (valore ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final superatiKey = tuttiSuperati.map((e) => chiave(e.nome)).toSet();
    final daSostenere =
        piano.where((c) => !superatiKey.contains(chiave(c.nome))).length;
    final int totaleEsami = piano.isNotEmpty
        ? piano.length
        : (grades.isNotEmpty ? grades.length : superati);
    final mancanti = !carrieraAttiva
        ? 0
        : piano.isNotEmpty
            ? daSostenere
            : ((totaleEsami - superati) < 0 ? 0 : totaleEsami - superati);

    // Avanzamento sugli esami: stessa logica dei CFU, ma contata sul
    // numero di prove del piano di studi invece che sui crediti.
    final pctEsami = totaleEsami > 0
        ? (superati / totaleEsami).clamp(0.0, 1.0).toDouble()
        : 0.0;

    // Solo le prenotazioni future, ordinate dalla piu' vicina.
    final oggi = DateTime.now();
    final prossimi = reservations.where((r) {
      final d = parseStudentDate(r.dataEsa);
      return d == null ||
          !d.isBefore(DateTime(oggi.year, oggi.month, oggi.day));
    }).toList()
      ..sort((a, b) {
        final da = parseStudentDate(a.dataEsa);
        final db = parseStudentDate(b.dataEsa);
        if (da == null || db == null) return 0;
        return da.compareTo(db);
      });

    // L'API restituisce nome/cognome tutti maiuscoli (es. "CARMINE
    // COPPOLA"): toCamelCase li riporta a "Carmine Coppola", gestendo bene
    // anche i cognomi composti ("DE MARTINO" -> "De Martino").
    final name =
        toCamelCase('${user.firstName ?? ''} ${user.lastName ?? ''}'.trim());
    final aa = detail?['aaIscrId']?.toString() ?? '—';
    final anno = detail?['annoCorso']?.toString();

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      // L'header blu resta fisso: solo il resto scorre sotto di lui.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------------- hero ----------------
          StudentHero(
            eyebrow: _greeting(context),
            title: name.isEmpty
                ? AppLocalizations.of(context).translate('home_student_fallback')
                : name,
            back: false,
            // Senza la pillola del corso la fascia puo' essere piu' bassa.
            height: 146,
            // Nome a 21: stessa misura dei titoli di sezione della home.
            titleSize: 21,
            // Saluto e nome sono un blocco unico e compatto.
            eyebrowGap: 2,
            // Il testo parte dalla stessa verticale di MATRICOLA nella card
            // (dock a 20 + padding interno 12 = 32).
            horizontalPadding: 32,
            // Spazio riservato alla foto (44 + aria).
            trailingReserve: 58,
            // Tinta unita della home: niente gradiente, niente alone.
            background: kHomeBlue,
            // Header blu pulito: niente profilo di edifici in filigrana.
            skyline: false,
            // La card della matricola risale di 30px sopra la fascia: qui
            // resta l'aria necessaria perche' ci stia a cavallo.
            bottomSpace: 34,
            // Saluto, nome e foto risalgono: niente spazio morto in alto.
            titleGap: 0,
            topSpace: 10,
            // La foto non occupa spazio nel flusso: il saluto parte subito
            // sotto la status bar e la foto resta allineata al nome.
            trailing: SizedBox(
              width: 44,
              height: 0,
              child: OverflowBox(
                maxHeight: 200,
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  // Centrata sulle due righe di testo e alzata di 4px.
                  offset: const Offset(0, -6),
                  child: StudentProfileAvatar(
                    image: auth.profileImage,
                    // 44px di diametro: il minimo tocco comodo su iOS.
                    radius: 22,
                    // Niente anello bianco: cerchio netto.
                    ring: false,
                  ),
                ),
              ),
            ),
            // Nella fascia blu restano solo saluto, nome e foto: la pillola
            // con il corso di laurea e' stata tolta.
          ),

          // ---------------- dock: id-strip ----------------
          // Fisso insieme all'header: come la matricola/anno stava prima,
          // non deve scomparire scorrendo (l'utente lo vuole "bloccato").
          StudentDock(
            // 30px sopra la fascia: la card resta a cavallo, circa meta' sul
            // blu e meta' sul chiaro.
            lift: 30,
            child: StudentIdHighlight(
              idLabel: AppLocalizations.of(context).translate('home_id_label'),
              idValue: (career['matricola'] ?? '—').toString(),
              aaLabel: AppLocalizations.of(context)
                  .translate('home_year_enrolled_label'),
              aaValue: aa,
              yearLabel:
                  AppLocalizations.of(context).translate('home_year_label'),
              yearValue: anno == null ? '—' : '$anno°',
              copiedMessage:
                  AppLocalizations.of(context).translate('home_id_copied'),
            ),
          ),

          Expanded(
            // Niente Clip.none qui: lasciava che il contenuto scrollato
            // (es. "Ultimi voti") dipingesse sopra l'header blu fisso
            // quando si scorreva verso l'alto oltre il bordo superiore
            // dello scroll — esattamente la sovrapposizione segnalata.
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ---------------- quick actions ----------------
                        Row(
                          children: [
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.contact_page_outlined,
                                filled: true,
                                tint: kHomeBlue,
                                label: AppLocalizations.of(context)
                                    .translate('qa_card'),
                                // Tessera e Appelli sono tab della shell:
                                // si accende la tab, non si apre una copia
                                // della schermata sopra la Home.
                                onTap: () =>
                                    apriTabStudente(context, '/qrCodePage'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.calendar_today_outlined,
                                filled: true,
                                tint: kHomeBlue,
                                label: AppLocalizations.of(context)
                                    .translate('qa_exams'),
                                onTap: () => apriTabStudente(
                                    context, '/listaAppelliStudent'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.attach_money_rounded,
                                filled: true,
                                tint: kHomeBlue,
                                label: AppLocalizations.of(context)
                                    .translate('qa_fees'),
                                onTap: () => Navigator.pushNamed(
                                    context, '/feesStudent'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.menu_book_rounded,
                                filled: true,
                                tint: kHomeBlue,
                                label: AppLocalizations.of(context)
                                    .translate('qa_courses'),
                                onTap: () => Navigator.pushNamed(
                                    context, '/courseStudent'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ---------------- prossimo appello ----------------
                        // Senza prenotazioni la sezione sparisce del tutto:
                        // niente titolo e niente stato vuoto.
                        if (prossimi.isNotEmpty)
                          StudentSectionTitle(
                            AppLocalizations.of(context)
                                .translate('next_exam_title'),
                            action: AppLocalizations.of(context)
                                .translate('action_all'),
                            onAction: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ListaAppelliPage(
                                    filtroIniziale: FiltroAppelli.prenotati),
                              ),
                            ),
                          ),
                        if (prossimi.isNotEmpty) ...[
                          _nextCard(prossimi.first),
                          const SizedBox(height: 20),
                        ],

                        // ---------------- percorso accademico ----------------
                        StudentSectionTitle(
                          AppLocalizations.of(context)
                              .translate('academic_path_title'),
                          action: AppLocalizations.of(context)
                              .translate('action_transcript'),
                          onAction: () =>
                              apriTabStudente(context, '/carrerStudent'),
                        ),
                        // Layout "W7 - Filetto in mezzo": due anelli
                        // affiancati (crediti ed esami) separati da un
                        // filetto verticale che prosegue idealmente nei
                        // filetti del piede con le medie.
                        StudentCard(
                          padding: const EdgeInsets.all(17),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: _anelloVoce(
                                        percent: pct,
                                        valore: '${(pct * 100).round()}%',
                                        dentro: AppLocalizations.of(context)
                                            .translate('cfu_label'),
                                        titolo: AppLocalizations.of(context)
                                            .translate('credits_label'),
                                        sotto: '${cfu.toInt()} / '
                                            '${total.toInt()}',
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      color: AppColors.lineColor,
                                    ),
                                    Expanded(
                                      child: _anelloVoce(
                                        percent: pctEsami,
                                        valore: '$superati',
                                        suffisso: '/$totaleEsami',
                                        dentro: AppLocalizations.of(context)
                                            .translate('exam_count_label'),
                                        titolo: AppLocalizations.of(context)
                                            .translate('exam_count_label'),
                                        sotto: '$mancanti '
                                            '${AppLocalizations.of(context).translate('remaining_suffix')}',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Le medie restano nella stessa card: sono lo
                              // stesso libretto, non un dato a parte.
                              _piedeMedie(context, avgAri, avg),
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
        ],
      ),
    );
  }


  /// Colonna "anello + voce + dettaglio" della card Percorso accademico
  /// (layout W7). L'anello resta il protagonista; sotto, la voce in
  /// maiuscoletto blu e il dato in chiaro.
  Widget _anelloVoce({
    required double percent,
    required String valore,
    required String dentro,
    required String titolo,
    required String sotto,
    String? suffisso,
  }) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StudentRing(
            percent: percent,
            value: valore,
            suffix: suffisso,
            label: dentro,
            size: 88,
            // Tinta unita: il blu della home, senza sfumature sull'arco.
            color: kHomeBlue,
            colorEnd: kHomeBlue,
          ),
          const SizedBox(height: 8),
          Text(
            titolo.toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: .9,
              fontWeight: FontWeight.w800,
              color: kHomeBlue,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sotto,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.inkFaint,
            ),
          ),
        ],
      );

  /// Piede della card: le medie disponibili, divise dagli stessi filetti
  /// che separano i due anelli. Se l'API non ha ancora restituito nessuna
  /// media, il piede sparisce del tutto invece di mostrare degli zeri.
  Widget _piedeMedie(
    BuildContext context,
    AverageInfo? aritmetica,
    AverageInfo? ponderata,
  ) {
    final t = AppLocalizations.of(context);
    final voci = <List<String>>[];
    if (aritmetica != null && aritmetica.trenta > 0) {
      voci.add([
        t.translate('average_short_label'),
        _formatMedia(aritmetica.trenta),
      ]);
    }
    if (ponderata != null && ponderata.trenta > 0) {
      voci.add([
        t.translate('weighted_short_label'),
        _formatMedia(ponderata.trenta),
      ]);
    }
    if (ponderata != null && ponderata.centodieci > 0) {
      voci.add([
        t.translate('estimated_grade_label'),
        '${ponderata.centodieci.round()}/110',
      ]);
    }
    if (voci.isEmpty) return const SizedBox.shrink();

    final celle = <Widget>[];
    for (var i = 0; i < voci.length; i++) {
      if (i > 0) {
        celle.add(Container(width: 1, color: AppColors.lineColor));
      }
      celle.add(Expanded(child: _cellaMedia(voci[i][0], voci[i][1])));
    }

    return Column(
      children: [
        const SizedBox(height: 14),
        Divider(height: 1, thickness: 1, color: AppColors.lineColor),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: celle,
          ),
        ),
      ],
    );
  }

  /// Singola cella del piede: valore in blu sopra, etichetta sotto.
  Widget _cellaMedia(String etichetta, String valore) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            valore,
            style: displayStyle(size: 15, weight: FontWeight.w700)
                .copyWith(color: kHomeBlue),
          ),
          const SizedBox(height: 2),
          Text(
            etichetta.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w800,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      );

  /// Card del prossimo appello prenotato: interpreta la data restituita dalle
  /// API e mostra tipo di prova, orario, docente e aula.
  Widget _nextCard(ReservationInfo r) {
    final raw = (r.dataEsa ?? '').toString();
    // Parser unico condiviso con tutto il resto dell'app: qui c'era una
    // seconda implementazione fatta a mano che perdeva l'orario, non
    // gestiva le date separate da trattino e sbagliava l'ordine dei campi
    // sui formati ISO parziali.
    final DateTime? data = parseStudentDate(raw);

    const mesi = [
      'GEN',
      'FEB',
      'MAR',
      'APR',
      'MAG',
      'GIU',
      'LUG',
      'AGO',
      'SET',
      'OTT',
      'NOV',
      'DIC',
    ];
    final String day = data == null ? '—' : data.day.toString();
    final String month = data == null ? '' : mesi[data.month - 1];

    final bool haOra = data != null && (data.hour != 0 || data.minute != 0);
    final String ora = haOra
        ? '${data.hour.toString().padLeft(2, '0')}:'
            '${data.minute.toString().padLeft(2, '0')}'
        : '';
    final String appelloFallback =
        AppLocalizations.of(context).translate('exam_fallback');
    final String tipo = _arabo(
        (r.desApp ?? '').trim().isEmpty ? appelloFallback : r.desApp!.trim());
    // Se l'orario non arriva nella data, viene cercato nei campi testuali.
    final String oraTesto = ora.isNotEmpty
        ? ora
        : _orarioDaTesto('${r.note ?? ''} ${r.desApp ?? ''} '
            '${r.nomeAppello ?? ''} $raw');
    final String docente = '${r.nomePres ?? ''} ${r.cognomePres ?? ''}'.trim();
    final String aula = (r.aulaDes ?? '').trim();
    const mesiLunghi = [
      'gennaio',
      'febbraio',
      'marzo',
      'aprile',
      'maggio',
      'giugno',
      'luglio',
      'agosto',
      'settembre',
      'ottobre',
      'novembre',
      'dicembre',
    ];

    final loc = AppLocalizations.of(context);
    final String etichettaAula = loc.translate('room_label');
    final String etichettaAulaMaiuscola = etichettaAula.isEmpty
        ? etichettaAula
        : '${etichettaAula[0].toUpperCase()}${etichettaAula.substring(1)}';

    // Righe "etichetta / valore": ognuna compare solo se il dato c'e'.
    final List<List<String>> righe = [
      [loc.translate('exam_fallback'), tipo],
      if (aula.isNotEmpty) [etichettaAulaMaiuscola, aula],
      if (docente.isNotEmpty)
        [loc.translate('teacher_label'), '${loc.translate('professor_prefix')} $docente'],
      if (data != null)
        [
          loc.translate('date_and_time_label'),
          '${data.day} ${mesiLunghi[data.month - 1]} ${data.year}',
        ],
    ];

    return StudentNextCard(
      eyebrow: loc.translate('booked_status'),
      title: _arabo(r.nomeAppello ?? appelloFallback),
      day: day,
      month: month,
      time: oraTesto,
      rows: righe,
      accent: kHomeBlue,
      // Porta alla bacheca appelli, scheda "Prenotati" — non alla vecchia
      // pagina dedicata alle prenotazioni.
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const ListaAppelliPage(filtroIniziale: FiltroAppelli.prenotati),
        ),
      ),
    );
  }

  /// Formatta una media voti senza farla sembrare un prezzo: interi come
  /// "30" invece di "30,00", decimali solo quando servono ("27,5").
  String _formatMedia(double v) {
    final arrotondata = (v * 100).round() / 100;
    if (arrotondata == arrotondata.roundToDouble()) {
      return arrotondata.toInt().toString();
    }
    var testo = arrotondata.toStringAsFixed(2).replaceAll('.', ',');
    if (testo.endsWith('0')) testo = testo.substring(0, testo.length - 1);
    return testo;
  }

  /// Converte i numeri romani (I..V) usati dalle API in cifre arabe.
  String _arabo(String testo) {
    const mappa = {'I': '1', 'II': '2', 'III': '3', 'IV': '4', 'V': '5'};
    return testo.replaceAllMapped(
      RegExp(r'\b(III|II|IV|V|I)\b'),
      (m) => mappa[m.group(0)] ?? m.group(0)!,
    );
  }

  /// Estrae un orario `HH:mm` da un testo libero (note, descrizione, data).
  String _orarioDaTesto(String testo) {
    final match =
        RegExp(r'\b([01]?\d|2[0-3])[:.]([0-5]\d)\b').firstMatch(testo);
    if (match == null) return '';
    final ore = match.group(1)!.padLeft(2, '0');
    return '$ore:${match.group(2)}';
  }

}

