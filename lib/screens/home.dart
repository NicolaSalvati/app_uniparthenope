import 'dart:async';

import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/exam_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    await StudentUtils.anagrafeUser(context, user);
    if (!mounted) return;
    unawaited(AuthUtilsFunction.userImg(context));
    unawaited(StudentUtils.fetchDataAndUpdateStats(context, user));
    unawaited(StudentUtils.allCourseStudent(context, user));
    unawaited(StudentUtils.allReservationStudent(context, user));
    unawaited(StudentUtils.taxesStudent(context, user));
    // Appelli precaricati subito dopo l'autenticazione: il service li richiede
    // in parallelo a blocchi di 3 insegnamenti.
    unawaited(CheckExamUtils.allAppelliStudent(context, user));
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 13) return 'Buongiorno,';
    if (hour < 18) return 'Buon pomeriggio,';
    return 'Buonasera,';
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
    final grades = exams.allExamStudent ?? <ExamData>[];
    final reservations = exams.allReservationInfo ?? <ReservationInfo>[];

    // "Superato" e' l'esito 'S' dell'API, non semplicemente avere un voto:
    // le idoneita' sono superate ma non hanno un voto numerico. Filtrare
    // solo su voto != null le faceva contare come "da sostenere" pur
    // essendo gia' passate (bug segnalato: 11 esami fatti ma "7 superati").
    final tuttiSuperati = grades
        .where((e) => (e.status.esito ?? '').toUpperCase() == 'S')
        .toList();
    // "Ultimi voti" mostra un voto: le idoneita' senza voto non ci stanno.
    final passed = tuttiSuperati.where((e) => e.status.voto != null).toList();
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
            eyebrow: _greeting,
            title: name.isEmpty ? 'Studente' : name,
            back: false,
            height: 168,
            // Il dock bianco sotto (matricola/anno) risale di 24px sopra
            // l'header (StudentDock usa Transform.translate(0,-24)): con
            // meno spazio qui la pillola del corso ci finiva sotto.
            bottomSpace: 32,
            // Saluto, nome e foto risalgono: niente spazio morto in alto.
            titleGap: 0,
            topSpace: 0,
            // La foto non occupa spazio nel flusso: il saluto parte subito
            // sotto la status bar e la foto resta allineata al nome.
            trailing: SizedBox(
              width: 62,
              height: 0,
              child: OverflowBox(
                maxHeight: 200,
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: const Offset(0, 18),
                  child: StudentProfileAvatar(
                    image: auth.profileImage,
                    radius: 30,
                  ),
                ),
              ),
            ),
            // Margine a destra: senza, la pillola (senza larghezza propria)
            // si estende sotto la foto profilo che galleggia lì.
            child: Padding(
              padding: const EdgeInsets.only(right: 74),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  border: Border.all(color: Colors.white.withValues(alpha: .2)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (career['cdsDes'] ?? 'Corso di laurea').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // ---------------- dock: id-strip ----------------
          // Fisso insieme all'header: come la matricola/anno stava prima,
          // non deve scomparire scorrendo (l'utente lo vuole "bloccato").
          StudentDock(
            child: StudentIdStrip(cells: [
              ['Matricola', (career['matricola'] ?? '—').toString()],
              ['Anno acc.', aa],
              ['Anno', anno == null ? '—' : '$anno°'],
            ]),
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
                                label: 'Tessera',
                                onTap: () =>
                                    Navigator.pushNamed(context, '/qrCodePage'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.calendar_today_outlined,
                                label: 'Appelli',
                                onTap: () => Navigator.pushNamed(
                                    context, '/listaAppelliStudent'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.attach_money_rounded,
                                label: 'Tasse',
                                green: true,
                                onTap: () => Navigator.pushNamed(
                                    context, '/feesStudent'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.chat_bubble_outline_rounded,
                                label: 'Corsi',
                                onTap: () => Navigator.pushNamed(
                                    context, '/courseStudent'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ---------------- percorso accademico ----------------
                        StudentSectionTitle(
                          'Percorso accademico',
                          action: 'Libretto →',
                          onAction: () =>
                              Navigator.pushNamed(context, '/carrerStudent'),
                        ),
                        StudentCard(
                          padding: const EdgeInsets.all(17),
                          child: Row(
                            children: [
                              StudentRing(
                                percent: pct,
                                value: '${(pct * 100).round()}%',
                                label: 'CFU',
                                size: 86,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text.rich(
                                      TextSpan(children: [
                                        TextSpan(
                                          text: '${cfu.toInt()}',
                                          style: displayStyle(
                                              size: 25,
                                              weight: FontWeight.w700),
                                        ),
                                        TextSpan(
                                          text: ' / ${total.toInt()} CFU',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.inkSoft,
                                          ),
                                        ),
                                      ]),
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Stack(
                                        children: [
                                          Container(
                                              height: 8,
                                              color:
                                                  AppColors.primaryPaleColor),
                                          FractionallySizedBox(
                                            widthFactor: pct,
                                            child: Container(
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                gradient:
                                                    LinearGradient(colors: [
                                                  AppColors.primaryColor,
                                                  AppColors.greenColor,
                                                ]),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    Row(
                                      children: [
                                        _legend(AppColors.greenColor,
                                            '$superati superati'),
                                        const SizedBox(width: 14),
                                        _legend(
                                          AppColors.primaryPaleColor,
                                          '$mancanti da sostenere',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // ---------------- prossimo appello ----------------
                        StudentSectionTitle(
                          'Prossimo appello',
                          action: 'Tutti →',
                          onAction: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ListaAppelliPage(
                                  filtroIniziale: FiltroAppelli.prenotati),
                            ),
                          ),
                        ),
                        if (prossimi.isEmpty)
                          const StudentEmpty('Nessun appello prenotato')
                        else
                          _nextCard(prossimi.first),
                        const SizedBox(height: 20),

                        // ---------------- ultimi voti ----------------
                        StudentSectionTitle(
                          'Ultimi voti',
                          action: avg == null
                              ? null
                              : 'Media ${_formatMedia(avg.trenta)}',
                        ),
                        if (passed.isEmpty)
                          const StudentEmpty('Il libretto verrà mostrato qui')
                        else
                          _ultimiVoti(passed, avg?.trenta),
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

  Widget _legend(Color color, String text) => Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      );

  /// Card del prossimo appello prenotato: interpreta la data restituita dalle
  /// API e mostra tipo di prova, orario, docente e aula.
  Widget _nextCard(ReservationInfo r) {
    final raw = (r.dataEsa ?? '').toString();
    DateTime? data = DateTime.tryParse(raw);
    if (data == null && raw.contains('/')) {
      final parti = raw.split(RegExp(r'[/ :]'));
      if (parti.length >= 3) {
        final giorno = int.tryParse(parti[0]);
        final mese = int.tryParse(parti[1]);
        final anno = int.tryParse(parti[2]);
        if (giorno != null && mese != null && anno != null) {
          data = DateTime(anno < 100 ? 2000 + anno : anno, mese, giorno);
        }
      }
    }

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
    final String tipo =
        _arabo((r.desApp ?? '').trim().isEmpty ? 'Appello' : r.desApp!.trim());
    // Se l'orario non arriva nella data, viene cercato nei campi testuali.
    final String oraTesto = ora.isNotEmpty
        ? ora
        : _orarioDaTesto('${r.note ?? ''} ${r.desApp ?? ''} '
            '${r.nomeAppello ?? ''} $raw');
    final String line1 = oraTesto.isEmpty ? tipo : '$tipo \u00b7 ore $oraTesto';

    final String docente = '${r.nomePres ?? ''} ${r.cognomePres ?? ''}'.trim();
    final String aula = (r.aulaDes ?? '').trim();
    final List<String> dettagli = [
      if (docente.isNotEmpty) 'Prof. $docente',
      if (aula.isNotEmpty) aula,
    ];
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
    final String line2 = dettagli.isNotEmpty
        ? dettagli.join(' · ')
        : data == null
            ? ''
            : '${data.day} ${mesiLunghi[data.month - 1]} ${data.year}';

    return StudentNextCard(
      eyebrow: [
        'Prenotato',
        if (oraTesto.isNotEmpty) 'ore $oraTesto',
        if (aula.isNotEmpty) 'aula $aula',
      ].join(' \u00b7 '),
      title: _arabo(r.nomeAppello ?? 'Appello'),
      day: day,
      month: month,
      line1: line1,
      line2: line2,
      action: 'Dettagli',
      // Porta alla bacheca appelli, scheda "Prenotati" — non alla vecchia
      // pagina dedicata alle prenotazioni.
      onAction: () => Navigator.push(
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

  /// Card "Ultimi voti": intestazione, mini grafico a barre e righe con
  /// accento colorato a sinistra (stesso linguaggio visivo delle card Tasse).
  Widget _ultimiVoti(List<ExamData> passed, double? media) {
    final ordinati = [...passed]..sort((a, b) {
        final da = DateTime.tryParse((a.status.data ?? '').toString());
        final db = DateTime.tryParse((b.status.data ?? '').toString());
        if (da == null || db == null) return 0;
        return db.compareTo(da);
      });
    final ultimi = ordinati.take(4).toList();
    final cfuTotali =
        ultimi.fold<double>(0, (s, e) => s + (e.cfu ?? 0)).toInt();

    return StudentCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MEDIA PONDERATA',
                      style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkFaint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          media == null ? '—' : _formatMedia(media),
                          style:
                              displayStyle(size: 30, weight: FontWeight.w700),
                        ),
                        if (media != null) ...[
                          const SizedBox(width: 3),
                          const Text('/30',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkFaint)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primaryPaleColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$cfuTotali CFU',
                        style: displayStyle(
                            size: 15,
                            weight: FontWeight.w700,
                            color: AppColors.primaryDarkColor)),
                    const SizedBox(height: 2),
                    Text('ultimi ${ultimi.length} esami',
                        style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
          // Il mini grafico a barre mostrava di nuovo, in un altro formato,
          // gli stessi 4 esami elencati subito sotto (con le etichette
          // spesso tagliate a meta'): ripetizione inutile, tolto.
          const SizedBox(height: 16),
          for (final e in ultimi) _rigaVoto(e),
        ],
      ),
    );
  }

  /// Riga della card "Ultimi voti": card compatta con accento a sinistra,
  /// stesso linguaggio visivo delle card Tasse invece di righe con divisori.
  Widget _rigaVoto(ExamData e) {
    final lode = (e.status.lode ?? 0) >= 1;
    final voto = e.status.voto;
    final etichetta = lode ? '30L' : (voto?.toInt().toString() ?? 'OK');
    final eccellente = lode || (voto != null && voto >= 28);
    final accento =
        eccellente ? AppColors.greenColor : AppColors.primaryDarkColor;
    final sfondo =
        eccellente ? AppColors.greenPale : AppColors.primaryPaleColor;
    final data = DateTime.tryParse((e.status.data ?? '').toString());
    final dataTesto = data == null
        ? ''
        : '${data.day.toString().padLeft(2, '0')}/'
            '${data.month.toString().padLeft(2, '0')}/${data.year}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lineColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accento),
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sfondo,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: lode
                          ? Icon(Icons.emoji_events_rounded,
                              size: 19, color: accento)
                          : Text(
                              etichetta,
                              style: displayStyle(
                                size: 13,
                                weight: FontWeight.w700,
                                color: accento,
                              ),
                            ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _arabo(e.nome ?? 'Insegnamento'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkColor,
                            ),
                          ),
                          if (dataTesto.isNotEmpty || e.cfu != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              [
                                if (dataTesto.isNotEmpty) dataTesto,
                                if (e.cfu != null) '${e.cfu!.toInt()} CFU',
                              ].join('  ·  '),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (lode) ...[
                      const SizedBox(width: 8),
                      Text('30L',
                          style: displayStyle(
                              size: 13,
                              weight: FontWeight.w700,
                              color: accento)),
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
}
