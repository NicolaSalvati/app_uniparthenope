import 'dart:async';
import 'dart:math';

import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/qr_code_widget.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Student Card unica, fedele al mockup: testata azzurra con sigillo e onda,
/// foto grande, badge di iscrizione, dati anagrafici, codice dinamico con QR
/// rigenerabile ogni 60 secondi e azioni Wallet / PDF.
class PersonalCardPage extends StatefulWidget {
  const PersonalCardPage({super.key});

  @override
  State<PersonalCardPage> createState() => _PersonalCardPageState();
}

class _PersonalCardPageState extends State<PersonalCardPage> {
  static const int _durataCodice = 60;

  Timer? _timer;
  int _secondiRimanenti = _durataCodice;
  String _codiceSicurezza = '';
  bool _aggiornamentoInCorso = false;
  bool _avviato = false;
  // Conferma "aggiornato" mostrata accanto al bottone "Cambia" invece di
  // un toast in fondo schermo che finiva sovrapposto alla card del QR.
  bool _confermaAggiornato = false;

  @override
  void initState() {
    super.initState();
    _codiceSicurezza = _generaCodice();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondiRimanenti <= 1) {
        _rigeneraQr(automatico: true);
      } else {
        setState(() => _secondiRimanenti--);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.read<BottomNavBarProvider>().updateIndex(3);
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

  /// Codice di sicurezza mostrato sotto il QR (formato 0000-AA00-0000).
  String _generaCodice() {
    final rnd = Random(DateTime.now().millisecondsSinceEpoch);
    const lettere = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    String blocco(int n) =>
        List.generate(n, (_) => rnd.nextInt(10).toString()).join();
    final l1 = lettere[rnd.nextInt(lettere.length)];
    final l2 = lettere[rnd.nextInt(lettere.length)];
    return '${blocco(4)}-$l1$l2${blocco(2)}-${blocco(4)}';
  }

  /// Richiede un nuovo QR alle API e riparte con il conto alla rovescia.
  Future<void> _rigeneraQr({bool automatico = false}) async {
    if (_aggiornamentoInCorso) return;
    setState(() {
      _aggiornamentoInCorso = true;
      _secondiRimanenti = _durataCodice;
    });
    await AuthUtilsFunction.qrCodeImg(context);
    if (!mounted) return;
    setState(() {
      _aggiornamentoInCorso = false;
      _codiceSicurezza = _generaCodice();
      _secondiRimanenti = _durataCodice;
    });
    if (!automatico) {
      setState(() => _confermaAggiornato = true);
      Future.delayed(const Duration(milliseconds: 1600), () {
        if (mounted) setState(() => _confermaAggiornato = false);
      });
    }
  }

  void _nonDisponibile(String cosa) {
    showStudentToast(context,
        '$cosa ${AppLocalizations.of(context).translate('not_yet_available_suffix')}',
        icon: Icons.schedule_rounded, warning: true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.authenticatedUser?.user;
    final anagrafe = auth.anagrafeUser;
    final career = auth.selectedCareer ?? const <String, dynamic>{};
    if (user == null) return const StudentFrame(child: StudentLoading());

    final nome = (anagrafe?.nome ?? user.firstName ?? '').trim();
    final cognome = (anagrafe?.cognome ?? user.lastName ?? '').trim();
    // L'API restituisce nome/cognome tutti maiuscoli: toCamelCase li
    // riporta a "Carmine Coppola" (e "De Martino" per i cognomi composti).
    final fullName = toCamelCase('$nome $cognome'.trim());

    final now = DateTime.now();
    final inizio = now.month >= 9 ? now.year : now.year - 1;
    final aa = '$inizio/${((inizio + 1) % 100).toString().padLeft(2, '0')}';

    final dettaglio = career['dettaglioTratto'];
    final enrolledStatusFallback =
        AppLocalizations.of(context).translate('enrolled_student_status');
    final stato = dettaglio is Map
        ? (dettaglio['statoIscrDes'] ??
                dettaglio['statoDes'] ??
                enrolledStatusFallback)
            .toString()
        : enrolledStatusFallback;

    final facolta = career['facDes']?.toString();
    final corso = career['cdsDes']?.toString() ?? '\u2014';

    final minuti = (_secondiRimanenti ~/ 60).toString().padLeft(2, '0');
    final secondi = (_secondiRimanenti % 60).toString().padLeft(2, '0');

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      // Testata + identita' (foto/nome/badge) fisse in uno Stack di altezza
      // esplicita (niente margin negativo: Container non lo accetta, va in
      // assert-crash a runtime), poi solo la card e i bottoni sotto
      // scorrono, in un Expanded(SingleChildScrollView).
      child: Column(
        children: [
          SizedBox(
            // 246 testata - 54 di sovrapposizione + ~206 blocco identita'
            // (foto 102 + nome 30 + badge 32 + spaziature).
            height: 398,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
          // -------------------- testata --------------------
          SizedBox(
            height: 246,
            width: double.infinity,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-0.6, -1),
                      end: Alignment(0.6, 1),
                      colors: [
                        AppColors.primaryDarkColor,
                        AppColors.primaryColor,
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Piu' in alto di prima: la foto (che scende sotto)
                        // arriva a coprire fino a qui, e senza questo
                        // margine "PARTHENOPE" ci finiva dietro.
                        const SizedBox(height: 26),
                        Center(
                          child: Column(
                            children: [
                              Image.asset(
                                'assets/logoWhite.png',
                                height: 46,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                AppLocalizations.of(context)
                                    .translate('university_of_naples_label'),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  letterSpacing: 1.9,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryMidColor,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                AppLocalizations.of(context)
                                    .translate('parthenope_label'),
                                style: displayStyle(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 3.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -1,
                  height: 66,
                  child: CustomPaint(
                    painter: StudentWavePainter(
                      stroke: AppColors.primaryMidColor,
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  top: MediaQuery.of(context).padding.top,
                  child: const StudentBackButton(),
                ),
              ],
            ),
          ),

          // -------------------- identita' (fissa, non scorre) --------------
          Positioned(
            top: 246 - 54,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.canvasColor,
                    boxShadow: studentShadow,
                  ),
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: AppColors.primaryPaleColor,
                    backgroundImage:
                        studentProfileProvider(auth.profileImage),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    fullName.isEmpty
                        ? AppLocalizations.of(context)
                            .translate('home_student_fallback')
                        : fullName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(
                      size: 24,
                      weight: FontWeight.w700,
                      color: AppColors.primaryDarkColor,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [AppColors.greenPale, kGreenMid]),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.greenColor.withValues(alpha: .22),
                          blurRadius: 8,
                          offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: AppColors.greenColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$stato · $aa',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: kLodeGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
              ],
            ),
          ),

          // -------------------- contenuto scorrevole --------------------
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // -------------------- tessera unica "a biglietto" --------
                  // -------------------- tessera unica "a biglietto" --------
                  // Un'unica card invece di due riquadri separati: dati
                  // anagrafici sopra, QR sotto, divisi da una linea
                  // tratteggiata coi due "fori" ai lati \u2014 stesso linguaggio
                  // di un vero biglietto/boarding pass, non un modulo.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.canvasColor,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: AppColors.lineColor),
                        boxShadow: studentShadow,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        child: _campoIcona(
                                            Icons.badge_rounded,
                                            AppLocalizations.of(context)
                                                .translate(
                                                    'student_id_label'),
                                            career['matricola']?.toString())),
                                    const SizedBox(width: 14),
                                    Expanded(
                                        child: _campoIcona(
                                            Icons.cake_rounded,
                                            AppLocalizations.of(context)
                                                .translate('dob_label'),
                                            anagrafe?.dataNascita
                                                ?.split(' ')
                                                .first)),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        child: _campoIcona(
                                            Icons.fingerprint_rounded,
                                            AppLocalizations.of(context)
                                                .translate('cf_label'),
                                            anagrafe?.codFis ?? user.codFis,
                                            monospace: true)),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        child: _campoIcona(
                                            Icons.school_rounded,
                                            AppLocalizations.of(context)
                                                .translate(
                                                    'home_degree_fallback'),
                                            facolta == null || facolta.isEmpty
                                                ? corso
                                                : '$corso \u00b7 $facolta')),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          _TicketDivider(color: AppColors.lineColor),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      AppLocalizations.of(context)
                                          .translate('dynamic_code_label'),
                                      style: displayStyle(
                                        size: 16.5,
                                        weight: FontWeight.w700,
                                        color: AppColors.primaryDarkColor,
                                      ),
                                    ),
                                    const Spacer(),
                                    AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      child: _confermaAggiornato
                                          ? Container(
                                              key: const ValueKey('ok'),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 7),
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                    colors: [
                                                      AppColors.greenPale,
                                                      kGreenMid
                                                    ]),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize:
                                                    MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                      Icons.check_rounded,
                                                      size: 14,
                                                      color: kLodeGreen),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                      AppLocalizations.of(
                                                              context)
                                                          .translate(
                                                              'updated_label'),
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: kLodeGreen,
                                                      )),
                                                ],
                                              ),
                                            )
                                          : GestureDetector(
                                              key: const ValueKey('refresh'),
                                              onTap: _aggiornamentoInCorso
                                                  ? null
                                                  : () => _rigeneraQr(),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 7),
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      LinearGradient(colors: [
                                                    AppColors.primaryPaleColor,
                                                    AppColors.primaryMidColor,
                                                  ]),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          20),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    _aggiornamentoInCorso
                                                        ? SizedBox(
                                                            width: 13,
                                                            height: 13,
                                                            child:
                                                                CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color: AppColors
                                                                  .primaryDarkColor,
                                                            ),
                                                          )
                                                        : Icon(
                                                            Icons
                                                                .refresh_rounded,
                                                            size: 14,
                                                            color: AppColors
                                                                .primaryDarkColor),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      AppLocalizations.of(
                                                              context)
                                                          .translate(
                                                              'menu_change'),
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: AppColors
                                                            .primaryDarkColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                GestureDetector(
                                  onTap: _aggiornamentoInCorso
                                      ? null
                                      : () => _rigeneraQr(),
                                  child: Container(
                                    width: 196,
                                    height: 196,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white,
                                          AppColors.primaryPaleColor,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                          color: AppColors.primaryMidColor,
                                          width: 2),
                                    ),
                                    child: const QRCodeWidget(
                                      size: 168,
                                      borderWidth: 0,
                                      radius: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  AppLocalizations.of(context)
                                      .translate('card_qr_hint'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.inkSoft,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryPaleColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${AppLocalizations.of(context).translate('security_code_prefix')} $_codiceSicurezza  \u00b7  \u21bb $minuti:$secondi',
                                    style: TextStyle(
                                      fontSize: 11,
                                      letterSpacing: .6,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                      color: AppColors.primaryDarkColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // -------------------- azioni --------------------
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: () => _nonDisponibile(
                                AppLocalizations.of(context)
                                    .translate('wallet_label')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryDarkColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 17),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18)),
                            ),
                            icon: const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 18),
                            label: Text(
                              AppLocalizations.of(context)
                                  .translate('add_to_wallet_action'),
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _nonDisponibile(
                                AppLocalizations.of(context)
                                    .translate('export_pdf_label')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryDarkColor,
                              backgroundColor: AppColors.canvasColor,
                              side:
                                  BorderSide(color: AppColors.lineColor),
                              padding: const EdgeInsets.symmetric(vertical: 17),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18)),
                            ),
                            icon: const Icon(Icons.picture_as_pdf_outlined,
                                size: 18),
                            label: Text(
                              AppLocalizations.of(context)
                                  .translate('pdf_label'),
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Spazio finale: consente di scorrere oltre i bottoni
                  // "Aggiungi a Wallet" / "PDF" senza che la navbar li copra.
                  const SizedBox(height: 150),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Riga dati con icona: coerente con le tile del dettaglio appello
  /// (icona colorata + etichetta piccola sopra, valore serif sotto), invece
  /// del vecchio "etichetta/valore" spoglio da modulo.
  Widget _campoIcona(IconData icona, String etichetta, String? valore,
          {bool monospace = false}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icona, size: 13, color: AppColors.primaryDarkColor),
              const SizedBox(width: 5),
              Text(
                etichetta.toUpperCase(),
                style: TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            (valore == null || valore.trim().isEmpty)
                ? '\u2014'
                : valore.trim(),
            style: displayStyle(
              size: monospace ? 15 : 16,
              weight: FontWeight.w700,
              color: AppColors.primaryDarkColor,
              height: 1.3,
              letterSpacing: monospace ? .8 : null,
            ),
          ),
        ],
      );
}

/// Divisore "a biglietto": linea tratteggiata con due semicerchi che
/// bucano i bordi della card, come tra le due meta' di un boarding pass.
class _TicketDivider extends StatelessWidget {
  final Color color;
  const _TicketDivider({required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 20,
        child: CustomPaint(
          painter: _TicketDividerPainter(color),
          size: const Size(double.infinity, 20),
        ),
      );
}

class _TicketDividerPainter extends CustomPainter {
  final Color lineColor;
  const _TicketDividerPainter(this.lineColor);

  @override
  void paint(Canvas canvas, Size size) {
    const notchRadius = 12.0;
    final notchPaint = Paint()..color = AppColors.canvasColor;
    canvas.drawCircle(
        Offset(0, size.height / 2), notchRadius, notchPaint);
    canvas.drawCircle(
        Offset(size.width, size.height / 2), notchRadius, notchPaint);

    final dashPaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    const dashWidth = 6.0;
    const dashGap = 5.0;
    var x = notchRadius + 4;
    final y = size.height / 2;
    while (x < size.width - notchRadius - 4) {
      canvas.drawLine(
          Offset(x, y), Offset(x + dashWidth, y), dashPaint);
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _TicketDividerPainter oldDelegate) => false;
}
