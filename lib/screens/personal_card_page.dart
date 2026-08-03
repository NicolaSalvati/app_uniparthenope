import 'dart:async';
import 'dart:math' as math;

import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/widget/qr_code_widget.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Tessera studente - layout "Medaglione / Colonnine".
///
/// Impianto, dall'alto: fascia blu verticale sul bordo sinistro col tasto
/// indietro tondo in cima, marchio dell'ateneo centrato (logo.png + nome
/// esteso), foto rotonda dentro un anello di avanzamento, nome, i sei dati
/// su due righe di tre colonnine e infine il QR grande, rigenerato ogni 60
/// secondi, con le azioni Wallet e PDF.
///
/// I due protagonisti sono la foto e il QR: i dati restano volutamente in
/// secondo piano - testo piccolo e grigio, nessun riquadro attorno.
class PersonalCardPage extends StatefulWidget {
  const PersonalCardPage({super.key});

  @override
  State<PersonalCardPage> createState() => _PersonalCardPageState();
}

class _PersonalCardPageState extends State<PersonalCardPage> {
  /// Validita' del QR prima della rigenerazione automatica.
  static const int _durataCodice = 60;

  /// Larghezza della fascia blu verticale a sinistra.
  static const double _fascia = 44;

  Timer? _timer;
  int _secondiRimanenti = _durataCodice;
  bool _aggiornamentoInCorso = false;
  bool _avviato = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondiRimanenti <= 1) {
        _rigeneraQr();
      } else {
        setState(() => _secondiRimanenti--);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_avviato) {
      _avviato = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rigeneraQr();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Chiede un nuovo QR alle API e fa ripartire il conto alla rovescia.
  Future<void> _rigeneraQr() async {
    if (_aggiornamentoInCorso) return;
    setState(() {
      _aggiornamentoInCorso = true;
      _secondiRimanenti = _durataCodice;
    });
    await AuthUtilsFunction.qrCodeImg(context);
    if (!mounted) return;
    setState(() {
      _aggiornamentoInCorso = false;
      _secondiRimanenti = _durataCodice;
    });
  }

  void _nonDisponibile(String cosa) {
    final suffisso = AppLocalizations.of(context).translate(
        'not_yet_available_suffix',
        fallback: 'non e\u0300 ancora disponibile');
    showStudentToast(context, '$cosa $suffisso',
        icon: Icons.schedule_rounded, warning: true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.authenticatedUser?.user;
    final anagrafe = auth.anagrafeUser;
    final career = auth.selectedCareer ?? const <String, dynamic>{};
    if (user == null) return const StudentFrame(child: StudentLoading());

    final loc = AppLocalizations.of(context);
    final topSafe = MediaQuery.of(context).padding.top;

    // L'API restituisce nome e cognome tutti maiuscoli: toCamelCase li
    // riporta a "Mario Rossi" (e "De Martino" per i cognomi composti).
    final nome = (anagrafe?.nome ?? user.firstName ?? '').trim();
    final cognome = (anagrafe?.cognome ?? user.lastName ?? '').trim();
    final fullName = toCamelCase('$nome $cognome'.trim());

    final now = DateTime.now();
    final inizio = now.month >= 9 ? now.year : now.year - 1;
    final aa = '$inizio/${((inizio + 1) % 100).toString().padLeft(2, '0')}';

    final dettaglio = career['dettaglioTratto'];
    final statoFallback =
        loc.translate('enrolled_student_status', fallback: 'Iscritto');
    final stato = dettaglio is Map
        ? (dettaglio['statoIscrDes'] ?? dettaglio['statoDes'] ?? statoFallback)
            .toString()
        : statoFallback;

    return StudentFrame(
      backgroundColor: AppColors.canvasColor,
      child: Stack(
        children: [
          // ---------------- fascia blu verticale ----------------
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            width: _fascia,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0C233B),
                    AppColors.primaryDarkColor,
                    AppColors.primaryColor,
                  ],
                  stops: const [0, .55, 1],
                ),
              ),
              alignment: Alignment.center,
              // Il margine in alto compensa il tasto indietro: senza, la
              // scritta verticale gli finirebbe addosso.
              child: Padding(
                padding: EdgeInsets.only(top: topSafe + 46),
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    loc
                        .translate('card_side_label', fallback: 'Studente')
                        .toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 7,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ---------------- contenuto ----------------
          Positioned.fill(
            left: _fascia,
            child: SafeArea(
              left: false,
              child: LayoutBuilder(
                builder: (context, vincoli) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: vincoli.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                        child: Column(
                          children: [
                            _marchio(loc),
                            const SizedBox(height: 12),
                            _filetto(),
                            const SizedBox(height: 18),
                            _medaglione(auth, stato),
                            const SizedBox(height: 15),
                            Text(
                              loc
                                  .translate('student_card_kind_label',
                                      fallback: 'Tessera studente')
                                  .toUpperCase(),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4.4,
                                color: AppColors.primaryColor,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              fullName.isEmpty
                                  ? loc.translate('home_student_fallback')
                                  : fullName,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: displayStyle(
                                size: 26,
                                weight: FontWeight.w700,
                                color: AppColors.inkColor,
                                height: 1.05,
                                letterSpacing: -.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _colonnine(loc, anagrafe, user, career, aa),
                            Expanded(child: _zonaQr(loc)),
                            _azioni(loc),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ---------------- tasto indietro, tondo, sulla fascia ----------
          Positioned(
            top: topSafe + 6,
            left: 5,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => StudentBackButton.indietro(context),
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .18),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: .44)),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 15, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Pezzi della schermata
  // -------------------------------------------------------------------------

  /// Logo dell'ateneo (assets/logo.png) accanto al nome esteso, centrati.
  Widget _marchio(AppLocalizations loc) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('assets/logo.png', height: 34, fit: BoxFit.contain),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                loc
                    .translate('university_of_naples_label',
                        fallback: 'Universita\u0300 degli Studi di Napoli')
                    .toUpperCase(),
                style: TextStyle(
                  fontSize: 6.8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  height: 1.35,
                  color: AppColors.inkFaint,
                ),
              ),
              Text(
                loc
                    .translate('parthenope_label', fallback: 'Parthenope')
                    .toUpperCase(),
                style: displayStyle(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: AppColors.primaryDarkColor,
                  letterSpacing: 2.4,
                  height: 1.12,
                ),
              ),
            ],
          ),
        ],
      );

  /// Filetto che sfuma verso i due lati.
  Widget _filetto() => Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.lineColor.withValues(alpha: 0),
              AppColors.lineColor,
              AppColors.lineColor,
              AppColors.lineColor.withValues(alpha: 0),
            ],
            stops: const [0, .18, .82, 1],
          ),
        ),
      );

  /// Foto rotonda dentro l'anello verde, con alone azzurro e badge di stato.
  Widget _medaglione(AuthProvider auth, String stato) => SizedBox(
        width: 186,
        height: 194,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 186,
              height: 186,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primaryPaleColor,
                    AppColors.primaryPaleColor.withValues(alpha: 0),
                  ],
                  stops: const [0, .68],
                ),
              ),
            ),
            CustomPaint(
              size: const Size(186, 186),
              painter: _AnelloPainter(
                percentuale: .78,
                colore: AppColors.greenColor,
                sfondo: AppColors.lineColor,
              ),
            ),
            Positioned(
              top: 18,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.canvasColor,
                  boxShadow: studentShadow,
                ),
                child: CircleAvatar(
                  radius: 69,
                  backgroundColor: AppColors.primaryPaleColor,
                  backgroundImage: studentProfileProvider(auth.profileImage),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.canvasColor,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: kGreenMid),
                  boxShadow: studentShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.greenColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      stato.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                        color: kLodeGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  /// I sei dati: due righe da tre colonnine, divise da filetti verticali.
  Widget _colonnine(
    AppLocalizations loc,
    dynamic anagrafe,
    dynamic user,
    Map<String, dynamic> career,
    String aa,
  ) {
    final matricola = career['matricola']?.toString();
    final nascita = anagrafe?.dataNascita?.toString().split(' ').first;
    final codFis = (anagrafe?.codFis ?? user.codFis)?.toString();
    final dipartimento = career['facDes']?.toString();
    final corso = career['cdsDes']?.toString();

    return Column(
      children: [
        _riga([
          _campo(loc.translate('student_id_label'), matricola, mono: true),
          _campo(loc.translate('dob_label'), nascita),
          _campo(loc.translate('academic_year_label'), aa),
        ]),
        const SizedBox(height: 11),
        _riga([
          _campo(loc.translate('cf_label'), codFis, mono: true),
          _campo(loc.translate('department_label', fallback: 'Dipartimento'),
              dipartimento),
          _campo(loc.translate('course_label'), corso),
        ]),
      ],
    );
  }

  /// Tre colonnine affiancate, divise da due filetti verticali corti.
  Widget _riga(List<Widget> campi) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: campi[0]),
            _divisore(),
            Expanded(child: campi[1]),
            _divisore(),
            Expanded(child: campi[2]),
          ],
        ),
      );

  Widget _divisore() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Container(width: 1, color: AppColors.lineColor),
      );

  /// Etichetta minuscola sopra, valore piccolo e grigio sotto, centrati.
  Widget _campo(String etichetta, String? valore, {bool mono = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              etichetta.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 7,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
                color: AppColors.inkFaint,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              (valore == null || valore.trim().isEmpty)
                  ? '\u2014'
                  : valore.trim(),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: mono ? 10 : 11,
                fontWeight: FontWeight.w700,
                height: 1.24,
                letterSpacing: mono ? -.2 : null,
                color: AppColors.inkSoft,
              ),
            ),
          ],
        ),
      );

  /// QR grande: si tocca per rigenerarlo, sotto c'e' il conto alla rovescia.
  Widget _zonaQr(AppLocalizations loc) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _aggiornamentoInCorso ? null : _rigeneraQr,
              child: Container(
                width: 208,
                height: 208,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(color: AppColors.lineColor),
                  boxShadow: studentShadow,
                ),
                child: const QRCodeWidget(
                  size: 184,
                  borderWidth: 0,
                  radius: 10,
                ),
              ),
            ),
            const SizedBox(height: 9),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 13,
                  height: 13,
                  child: _aggiornamentoInCorso
                      ? CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryDarkColor,
                        )
                      : Center(
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: AppColors.primaryColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 7),
                Text(
                  '${loc.translate('qr_renew_in_prefix', fallback: 'Si rinnova tra')} ${_secondiRimanenti}s',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDarkColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _azioni(AppLocalizations loc) => Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: () => _nonDisponibile(
                  loc.translate('wallet_label', fallback: 'Wallet')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDarkColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
              label: Text(
                loc.translate('add_to_wallet_action',
                    fallback: 'Aggiungi a Wallet'),
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _nonDisponibile(
                  loc.translate('export_pdf_label', fallback: 'Esporta PDF')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.inkColor,
                backgroundColor: AppColors.canvasColor,
                side: BorderSide(color: AppColors.lineColor),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: Text(
                loc.translate('pdf_label', fallback: 'PDF'),
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      );
}

/// Anello di avanzamento attorno alla foto: traccia chiara sotto, arco verde
/// sopra che parte da ore 12 e gira in senso orario.
class _AnelloPainter extends CustomPainter {
  final double percentuale;
  final Color colore;
  final Color sfondo;

  const _AnelloPainter({
    required this.percentuale,
    required this.colore,
    required this.sfondo,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raggio = (size.width / 2) - 3;

    final traccia = Paint()
      ..color = sfondo
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(centro, raggio, traccia);

    final arco = Paint()
      ..color = colore
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: centro, radius: raggio),
      -math.pi / 2,
      2 * math.pi * percentuale.clamp(0.0, 1.0),
      false,
      arco,
    );
  }

  @override
  bool shouldRepaint(covariant _AnelloPainter oldDelegate) =>
      oldDelegate.percentuale != percentuale ||
      oldDelegate.colore != colore ||
      oldDelegate.sfondo != sfondo;
}
