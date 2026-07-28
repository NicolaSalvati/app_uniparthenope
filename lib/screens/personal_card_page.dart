import 'dart:async';
import 'dart:math';
import 'dart:ui' show FontFeature;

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
      showStudentToast(context, 'Codice QR aggiornato',
          icon: Icons.qr_code_2_rounded);
    }
  }

  void _nonDisponibile(String cosa) {
    showStudentToast(context, '$cosa non ancora disponibile',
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
    final stato = dettaglio is Map
        ? (dettaglio['statoIscrDes'] ??
                dettaglio['statoDes'] ??
                'Studente iscritto')
            .toString()
        : 'Studente iscritto';

    final facolta = career['facDes']?.toString();
    final corso = career['cdsDes']?.toString() ?? '\u2014';

    final minuti = (_secondiRimanenti ~/ 60).toString().padLeft(2, '0');
    final secondi = (_secondiRimanenti % 60).toString().padLeft(2, '0');

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      // Testata fissa in fondo allo Stack: il contenuto sotto scorre in un
      // riquadro separato (Positioned.fill) che parte sovrapposto di 54px,
      // stesso effetto visivo di prima ma la testata non si muove più
      // insieme allo scroll.
      child: Stack(
        children: [
          // -------------------- testata --------------------
          // Positioned esplicito (non SizedBox nudo): da figlio diretto di
          // uno Stack non riceverebbe piu' lo stretch a piena larghezza che
          // otteneva gratis da ListView.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            // Testata leggermente piu' alta: logo, onda e foto scendono un
            // poco verso il basso.
            height: 246,
            child: Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(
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
                        const SizedBox(height: 48),
                        Center(
                          child: Column(
                            children: [
                              // Logo ufficiale dell'ateneo (assets/logoWhite.png).
                              Image.asset(
                                'assets/logoWhite.png',
                                height: 52,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'UNIVERSITY OF NAPLES',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  letterSpacing: 1.9,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryMidColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'PARTHENOPE',
                                style: displayStyle(
                                  size: 15,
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
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: -1,
                  height: 66,
                  child: CustomPaint(
                    painter: StudentWavePainter(
                      fill: Colors.white,
                      stroke: AppColors.primaryMidColor,
                    ),
                  ),
                ),
                // Bottone indietro come vero figlio dello Stack (non un
                // overflow a-altezza-zero dentro la Column): dentro una
                // ListView, uno slot ad altezza zero non riceve MAI il tap
                // (lo sliver gli assegna un'area di hit-test nulla), motivo
                // per cui la freccia non rispondeva.
                Positioned(
                  left: 20,
                  top: MediaQuery.of(context).padding.top,
                  child: const StudentBackButton(),
                ),
              ],
            ),
          ),

          // -------------------- identita' --------------------
          Positioned.fill(
            top: 246 - 54,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: studentShadow,
                    ),
                    child: CircleAvatar(
                      radius: 46,
                      backgroundColor: AppColors.primaryPaleColor,
                      backgroundImage:
                          studentProfileProvider(auth.profileImage),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      fullName.isEmpty ? 'Studente' : fullName,
                      textAlign: TextAlign.center,
                      style: displayStyle(
                        size: 26,
                        weight: FontWeight.w700,
                        color: AppColors.primaryDarkColor,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.greenPale,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.greenColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$stato \u00b7 $aa',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: kLodeGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // -------------------- dati --------------------
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.lineColor),
                        boxShadow: studentShadow,
                      ),
                      child: Column(
                        children: [
                          // ID e data di nascita affiancati: sono valori
                          // brevi, in colonna unica sprecavano spazio e
                          // rendevano la card pi\u00f9 lunga del necessario.
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                  child: _campo('University ID',
                                      career['matricola']?.toString(),
                                      mostraDivider: false)),
                              const SizedBox(width: 20),
                              Expanded(
                                  child: _campo('Date of birth',
                                      anagrafe?.dataNascita?.split(' ').first,
                                      mostraDivider: false)),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.lineColor),
                          const SizedBox(height: 14),
                          _campo('Tax code', anagrafe?.codFis ?? user.codFis,
                              monospace: true),
                          _campo(
                            'Degree course',
                            facolta == null || facolta.isEmpty
                                ? corso
                                : '$corso \u00b7 $facolta',
                            ultimo: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // -------------------- codice dinamico --------------------
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.lineColor),
                        boxShadow: studentShadow,
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text(
                                'Codice dinamico',
                                style: displayStyle(
                                  size: 16.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.primaryDarkColor,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: _aggiornamentoInCorso
                                    ? null
                                    : () => _rigeneraQr(),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryPaleColor,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _aggiornamentoInCorso
                                          ? const SizedBox(
                                              width: 13,
                                              height: 13,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color:
                                                    AppColors.primaryDarkColor,
                                              ),
                                            )
                                          : const Icon(Icons.refresh_rounded,
                                              size: 14,
                                              color:
                                                  AppColors.primaryDarkColor),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Cambia',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryDarkColor,
                                        ),
                                      ),
                                    ],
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
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                    color: AppColors.primaryMidColor, width: 2),
                              ),
                              child: const QRCodeWidget(
                                size: 168,
                                borderWidth: 0,
                                radius: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Mostralo in segreteria, biblioteca o mensa.\nSi aggiorna ogni 60 secondi.',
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
                              'SEC $_codiceSicurezza  \u00b7  \u21bb $minuti:$secondi',
                              style: const TextStyle(
                                fontSize: 11,
                                letterSpacing: .6,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                                color: AppColors.primaryDarkColor,
                              ),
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
                            onPressed: () => _nonDisponibile('Wallet'),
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
                            label: const Text(
                              'Aggiungi a Wallet',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _nonDisponibile('Export PDF'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryDarkColor,
                              backgroundColor: Colors.white,
                              side:
                                  const BorderSide(color: AppColors.lineColor),
                              padding: const EdgeInsets.symmetric(vertical: 17),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18)),
                            ),
                            icon: const Icon(Icons.picture_as_pdf_outlined,
                                size: 18),
                            label: const Text(
                              'PDF',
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

  /// Riga dati: etichetta piccola maiuscola + valore serif.
  ///
  /// [mostraDivider] va a false per i campi affiancati in coppia in una
  /// Row (es. University ID + Date of birth): il divisore lo disegna il
  /// chiamante una volta sola, a piena larghezza, non ciascuno per conto suo.
  Widget _campo(String etichetta, String? valore,
          {bool ultimo = false,
          bool mostraDivider = true,
          bool monospace = false}) =>
      Padding(
        padding: EdgeInsets.only(bottom: ultimo ? 14 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Text(
                etichetta.toUpperCase(),
                style: const TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: Text(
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
            ),
            if (!ultimo && mostraDivider) ...[
              const SizedBox(height: 14),
              const Divider(
                  height: 1, thickness: 1, color: AppColors.lineColor),
              const SizedBox(height: 14),
            ],
          ],
        ),
      );
}
