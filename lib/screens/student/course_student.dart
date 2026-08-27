import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Riga del piano di studi: unisce il corso con il suo stato (voto/superamento)
/// e con il semestre ricavato dalla lista esami.
class VoceCorso {
  final String nome;
  final String codice;
  final double cfu;
  final int anno;
  final int semestre; // 1, 2 oppure 0 = annuale / non definito
  final bool superata;
  final double? voto;
  final bool lode;

  const VoceCorso({
    required this.nome,
    required this.codice,
    required this.cfu,
    required this.anno,
    required this.semestre,
    required this.superata,
    required this.voto,
    required this.lode,
  });
}

/// Schermata "Piano dei corsi": anello CFU, metriche, tab dinamiche per anno
/// (1..N, quindi anche 4 e 5 anno) e card corso divise per semestre.
class CourseStudentPage extends StatefulWidget {
  const CourseStudentPage({super.key});

  @override
  State<CourseStudentPage> createState() => _CourseStudentPageState();
}

class _CourseStudentPageState extends State<CourseStudentPage> {
  int _annoScelto = 1;
  bool _annoInizializzato = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carica();
    });
  }

  /// Scarica piano di studi, esami (per i semestri) e stato dei corsi.
  ///
  /// Il piano di studi e le statistiche esami sono richieste indipendenti
  /// (nessuna delle due usa il risultato dell'altra): partivano in serie,
  /// una dopo l'altra, raddoppiando l'attesa percepita all'apertura della
  /// pagina. Ora partono insieme; solo lo stato dei corsi deve aspettare
  /// il piano di studi, perché gli serve l'elenco appena scaricato.
  Future<void> _carica() async {
    final user = context.read<AuthProvider>().authenticatedUser?.user;
    if (user == null) return;

    final servonoStatistiche =
        context.read<ExamDataProvider>().allExamStudent == null;

    final corsiFuture = StudentUtils.allCourseStudent(context, user);
    final statsFuture = servonoStatistiche
        ? StudentUtils.fetchDataAndUpdateStats(context, user)
        : Future<void>.value();

    await corsiFuture;
    if (!mounted) return;

    final corsi = context.read<ExamDataProvider>().allCourseStudent ?? [];
    final statoFuture = corsi.isEmpty
        ? Future<void>.value()
        : StudentUtils.allStatusCourse(context, user, corsi);

    await Future.wait([statsFuture, statoFuture]);
  }

  String _chiave(String? codice, String? nome) {
    final c = (codice ?? '').trim();
    return c.isNotEmpty ? c.toUpperCase() : (nome ?? '').trim().toLowerCase();
  }

  /// Ricava il semestre da una descrizione testuale ("Primo Semestre", "II").
  int _semestreDa(String? valore) {
    final v = (valore ?? '').toLowerCase().trim();
    if (v.isEmpty) return 0;
    if (v.contains('annual')) return 0;
    if (v.contains('2') || v.contains('second') || v.startsWith('ii')) return 2;
    if (v.contains('1') || v.contains('prim') || v.startsWith('i')) return 1;
    return 0;
  }

  List<VoceCorso> _voci(
    List<CourseInfo> corsi,
    Map<String, StatusCourse> stati,
    List<ExamData> esami,
  ) {
    // I semestri arrivano dalla lista esami: e' l'unica sorgente che li espone.
    final semestri = <String, int>{};
    for (final e in esami) {
      var sem = _semestreDa(e.semestre);
      if (sem == 0) sem = _semestreDa(e.semestreDes);
      if (sem != 0) semestri[_chiave(e.codice, e.nome)] = sem;
    }

    return corsi.map((c) {
      final codice = c.codice.trim();
      final stato = stati[codice.isEmpty ? 'ad:${c.adId}' : codice];
      final superata = stato != null &&
          (stato.voto != null ||
              stato.stato.toLowerCase().contains('super') ||
              stato.tipo.toLowerCase().contains('ido'));
      var semestre = semestri[_chiave(c.codice, c.nome)] ?? 0;
      if (semestre == 0) {
        semestre = _semestreDa(c.semestreDes);
        if (semestre == 0) semestre = _semestreDa(c.semestre);
      }
      return VoceCorso(
        nome: c.nome,
        codice: codice,
        cfu: c.cfu,
        anno: c.annoId <= 0 ? 1 : c.annoId,
        semestre: semestre,
        superata: superata,
        voto: stato?.voto,
        lode: (stato?.lode ?? 0) >= 1,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExamDataProvider>();
    final auth = context.watch<AuthProvider>();
    final career = auth.selectedCareer ?? const <String, dynamic>{};
    final corsi = provider.allCourseStudent;

    final tutte = _voci(
      corsi ?? <CourseInfo>[],
      provider.statusCoursesMap ?? <String, StatusCourse>{},
      provider.allExamStudent ?? <ExamData>[],
    );

    // Anni disponibili: dal piano di studi e dalla durata legale del corso,
    // cosi vengono mostrati anche 4 e 5 anno quando la facolta' li prevede.
    final dettaglio = career['dettaglioTratto'];
    final durata = dettaglio is Map
        ? int.tryParse((dettaglio['durataAnni'] ?? '').toString()) ?? 0
        : 0;
    final anniDati = tutte.map((v) => v.anno).where((a) => a > 0).toSet();
    final annoDaiCorsi =
        anniDati.isEmpty ? 0 : anniDati.reduce((a, b) => a > b ? a : b);
    // La durata legale del corso comanda: su una triennale non compaiono mai
    // il 4° o il 5° anno, anche se il piano contiene insegnamenti fuori anno.
    var annoMassimo = durata > 0
        ? (annoDaiCorsi > 0 && annoDaiCorsi < durata ? annoDaiCorsi : durata)
        : annoDaiCorsi;
    if (annoMassimo <= 0) annoMassimo = 1;
    if (annoMassimo > 6) annoMassimo = 6;
    final anni = [for (var a = 1; a <= annoMassimo; a++) a];

    // Al primo caricamento il tab si posiziona sull'anno di corso corrente.
    if (!_annoInizializzato && tutte.isNotEmpty) {
      final annoCorso = dettaglio is Map
          ? int.tryParse((dettaglio['annoCorso'] ?? '').toString()) ?? 0
          : 0;
      if (annoCorso > 0 && annoCorso <= annoMassimo) _annoScelto = annoCorso;
      _annoInizializzato = true;
    }
    if (_annoScelto > annoMassimo) _annoScelto = annoMassimo;

    // Gli insegnamenti con anno oltre la durata legale confluiscono
    // nell'ultimo anno previsto, invece di generare tab inesistenti.
    final dellAnno = tutte
        .where((v) => _annoScelto == annoMassimo
            ? v.anno >= _annoScelto
            : v.anno == _annoScelto)
        .toList();
    final cfuAnno = dellAnno.fold<double>(0, (s, v) => s + v.cfu);
    final cfuFatti =
        dellAnno.where((v) => v.superata).fold<double>(0, (s, v) => s + v.cfu);
    final superati = dellAnno.where((v) => v.superata).length;
    final pct = cfuAnno > 0 ? (cfuFatti / cfuAnno).clamp(0.0, 1.0) : 0.0;

    final now = DateTime.now();
    final inizio = now.month >= 9 ? now.year : now.year - 1;
    final aa = dettaglio is Map && dettaglio['aaIscrId'] != null
        ? '${dettaglio['aaIscrId']}/${((int.tryParse(dettaglio['aaIscrId'].toString()) ?? inizio) + 1) % 100}'
        : '$inizio/${((inizio + 1) % 100).toString().padLeft(2, '0')}';

    return StudentFrame(
      // Header fisso e solo il resto scorre sotto: stesso schema di
      // Libretto/Tasse, altrimenti l'header scompare scrollando e il
      // contenuto ci finisce sopra.
      bottomNavigationBar: const BottomNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: AppLocalizations.of(context).translate('academic_path_title'),
            title: AppLocalizations.of(context).translate('menu_course_plan'),
            bottomSpace: 30,
            // La freccia torna alla home (sezione raggiunta direttamente).
            // Stesso blu piatto della home, non il gradiente di default.
            background: kStudentBlue,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${(career['cdsDes'] ?? AppLocalizations.of(context).translate('home_degree_fallback'))} \u00b7 $aa',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: .75),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '$_annoScelto${AppLocalizations.of(context).translate('year_ordinal_suffix')} \u00b7 ${cfuAnno.toInt()} CFU',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '$superati/${dellAnno.length} ${AppLocalizations.of(context).translate('passed_suffix')}',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: .85),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _progressoCfu(pct.toDouble()),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                // Il top a 26 (sommato al bottomSpace dell'header) e' lo
                // spazio deliberato fra la fascia blu e lo switch anni:
                // prima erano attaccati (nessun gap fra i due widget).
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 140),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ------------- tab anno dinamiche 1..N -------------
                    StudentTabs(
                      items: [
                        for (final a in anni)
                          '$a${AppLocalizations.of(context).translate('year_ordinal_suffix')}'
                      ],
                      selected: (_annoScelto - 1).clamp(0, anni.length - 1),
                      onChanged: (i) => setState(() => _annoScelto = anni[i]),
                    ),
                    const SizedBox(height: 20),

                    if (corsi == null && provider.courseLoadError != null)
                      StudentErrorState(
                        AppLocalizations.of(context)
                            .translate('course_plan_load_error'),
                        onRetry: _carica,
                      )
                    else if (corsi == null)
                      const SizedBox(height: 300, child: StudentLoading())
                    else if (dellAnno.isEmpty)
                      StudentEmpty(AppLocalizations.of(context)
                          .translate('no_courses_this_year'))
                    else
                      _timeline(dellAnno),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Barra di avanzamento CFU dell'header: track bianco a bassa opacita' con
  /// un secondo strato piu' tenue (effetto "doppio tono") e riempimento con
  /// un lieve degrade bianco pieno -> semi-trasparente, invece del look
  /// piatto di default di [LinearProgressIndicator].
  Widget _progressoCfu(double percentuale) {
    final p = percentuale.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 7,
        child: Stack(
          children: [
            Container(color: Colors.white.withValues(alpha: .16)),
            Container(
              margin: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            FractionallySizedBox(
              widthFactor: p,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: .85),
                      Colors.white,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: .35),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Blocchi in cui si divide il piano: un blocco per semestre (numero
  /// romano) piu', se presenti, gli insegnamenti senza semestre definito.
  List<_BloccoPiano> _blocchi(List<VoceCorso> voci) {
    final blocchi = <_BloccoPiano>[];
    final semestre1 = _ordina(voci.where((v) => v.semestre == 1).toList());
    final semestre2 = _ordina(voci.where((v) => v.semestre == 2).toList());
    final annuali = _ordina(
        voci.where((v) => v.semestre != 1 && v.semestre != 2).toList());

    final etichettaSemestre = AppLocalizations.of(context)
        .translate('table_semester_label', fallback: 'Semestre');

    if (semestre1.isNotEmpty) {
      blocchi.add(_BloccoPiano('$etichettaSemestre ${_romano(1)}', semestre1,
          semestrale: true));
    }
    if (semestre2.isNotEmpty) {
      blocchi.add(_BloccoPiano('$etichettaSemestre ${_romano(2)}', semestre2,
          semestrale: true));
    }
    if (annuali.isNotEmpty) {
      blocchi.add(_BloccoPiano(
        AppLocalizations.of(context)
            .translate('annual_courses_label', fallback: 'Corsi annuali'),
        annuali,
        semestrale: false,
      ));
    }
    return blocchi;
  }

  /// Ordina i corsi di un blocco: prima i superati, poi gli altri; a parita'
  /// di stato, alfabetico per nome (senza distinguere maiuscole/minuscole).
  /// Nessun criterio era stato specificato: e' una scelta di default,
  /// cambiabile facilmente (es. per CFU o per codice) se non va bene.
  List<VoceCorso> _ordina(List<VoceCorso> voci) {
    final ordinati = [...voci];
    ordinati.sort((a, b) {
      if (a.superata != b.superata) return a.superata ? -1 : 1;
      return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
    });
    return ordinati;
  }

  String _romano(int n) {
    const numerali = ['I', 'II', 'III', 'IV', 'V', 'VI'];
    if (n < 1 || n > numerali.length) return '$n';
    return numerali[n - 1];
  }

  /// Timeline dei semestri: filo verticale, nodo per blocco (verde con
  /// spunta se tutti i corsi sono superati, blu numerato altrimenti) e,
  /// per ogni blocco, una tabella Corso/CFU/Stato invece delle card colorate.
  Widget _timeline(List<VoceCorso> voci) {
    final blocchi = _blocchi(voci);
    // Il numero nel nodo conta solo i blocchi che sono davvero un semestre:
    // "Corsi annuali" non e' il semestre 1, quindi resta fuori da questo
    // conteggio (altrimenti mostrerebbe sempre "1" per errore).
    var numeroSemestre = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocchi.length; i++)
          _rigaBlocco(
            blocchi[i],
            blocchi[i].semestrale ? ++numeroSemestre : 0,
            i < blocchi.length - 1,
          ),
      ],
    );
  }

  Widget _rigaBlocco(_BloccoPiano blocco, int numero, bool continua) {
    final completo =
        blocco.voci.isNotEmpty && blocco.voci.every((v) => v.superata);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                _nodo(completo, blocco.semestrale, numero),
                if (continua)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      color: AppColors.lineColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: continua ? 26 : 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    blocco.titolo,
                    style: displayStyle(size: 14, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  _tabellaHeader(),
                  for (final v in blocco.voci) _tabellaRiga(v),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Nodo della timeline: pieno e con spunta se il blocco e' completo;
  /// altrimenti un cerchio numerato per i veri semestri, o un pallino
  /// neutro con icona per "Corsi annuali" (che non e' un semestre e non
  /// deve mostrare un numero fuorviante, es. sempre "1").
  Widget _nodo(bool completo, bool semestrale, int numero) {
    if (completo) {
      return Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.greenColor,
        ),
        child: const Icon(Icons.check, size: 12, color: Colors.white),
      );
    }
    if (!semestrale) {
      return Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.inkFaint.withValues(alpha: .15),
          border: Border.all(color: AppColors.inkFaint, width: 2),
        ),
        child: Icon(Icons.event_note_rounded,
            size: 12, color: AppColors.inkSoft),
      );
    }
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primaryPaleColor,
        border: Border.all(color: AppColors.primaryColor, width: 2),
      ),
      child: Text(
        '$numero',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: AppColors.primaryDarkColor,
        ),
      ),
    );
  }

  /// Intestazione della tabella: Corso \u00b7 CFU \u00b7 Stato, maiuscolo e sottile.
  Widget _tabellaHeader() => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                AppLocalizations.of(context)
                    .translate('table_course_label', fallback: 'Corso')
                    .toUpperCase(),
                style: _stileColonna(),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 34,
              child: Text(
                AppLocalizations.of(context)
                    .translate('cfu_label')
                    .toUpperCase(),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _stileColonna(),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 66,
              child: Text(
                AppLocalizations.of(context).translate('state').toUpperCase(),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _stileColonna(),
              ),
            ),
          ],
        ),
      );

  TextStyle _stileColonna() => TextStyle(
        fontSize: 8.5,
        letterSpacing: .5,
        fontWeight: FontWeight.w800,
        color: AppColors.inkFaint,
      );

  /// Riga della tabella: titolo del corso, CFU e stato testuale.
  Widget _tabellaRiga(VoceCorso v) {
    final String stato = v.superata
        ? (v.lode
            ? '30L'
            : AppLocalizations.of(context).translate('exam_passed_state'))
        : AppLocalizations.of(context)
            .translate('course_status_attended', fallback: 'Frequentato');
    final Color coloreStato =
        v.superata ? AppColors.greenColor : AppColors.primaryColor;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.lineColor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              v.nome,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.inkColor,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 34,
            child: Text(
              v.cfu.toInt().toString(),
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSoft,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 66,
            child: Text(
              stato,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: coloreStato,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un blocco della timeline del piano di studi: un semestre (o gli
/// insegnamenti senza semestre) con il relativo elenco di corsi.
class _BloccoPiano {
  final String titolo;
  final List<VoceCorso> voci;

  /// true per i blocchi Semestre I/II, false per "Corsi annuali": serve al
  /// nodo della timeline per decidere se mostrare un numero o un pallino
  /// neutro (un blocco non-semestre non e' "il semestre 1").
  final bool semestrale;
  const _BloccoPiano(this.titolo, this.voci, {required this.semestrale});
}
