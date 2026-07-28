import 'dart:async';
import 'dart:math';
import 'dart:ui' show FontFeature;

import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/qr_code_widget.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Tessera del docente: speculare alla Student Card, con i dati che il
/// docente ha davvero (ID docente, ruolo, codice fiscale) al posto di
/// matricola/corso di laurea.
class PersonalCardProfessorPage extends StatefulWidget {
  const PersonalCardProfessorPage({super.key});

  @override
  State<PersonalCardProfessorPage> createState() =>
      _PersonalCardProfessorPageState();
}

class _PersonalCardProfessorPageState extends State<PersonalCardProfessorPage> {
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

  String _generaCodice() {
    final rnd = Random(DateTime.now().millisecondsSinceEpoch);
    const lettere = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    String blocco(int n) =>
        List.generate(n, (_) => rnd.nextInt(10).toString()).join();
    final l1 = lettere[rnd.nextInt(lettere.length)];
    final l2 = lettere[rnd.nextInt(lettere.length)];
    return '${blocco(4)}-$l1$l2${blocco(2)}-${blocco(4)}';
  }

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
    if (user == null) return const StudentFrame(child: StudentLoading());

    final nome = (anagrafe?.nome ?? user.firstName ?? '').trim();
    final cognome = (anagrafe?.cognome ?? user.lastName ?? '').trim();
    final fullName = toCamelCase('$nome $cognome'.trim());
    final docenteId = user.docenteId?.toString() ?? user.id?.toString() ?? '—';

    final minuti = (_secondiRimanenti ~/ 60).toString().padLeft(2, '0');
    final secondi = (_secondiRimanenti % 60).toString().padLeft(2, '0');

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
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
                Positioned(
                  left: 20,
                  top: MediaQuery.of(context).padding.top,
                  child: const StudentBackButton(),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -54),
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
                    backgroundImage: studentProfileProvider(auth.profileImage),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    fullName.isEmpty ? 'Docente' : fullName,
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
                      const Text(
                        'Personale docente',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: kLodeGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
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
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: _campo('ID docente', docenteId,
                                    mostraDivider: false)),
                            const SizedBox(width: 20),
                            Expanded(
                                child: _campo('Ruolo', 'Docente',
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
                            monospace: true, ultimo: true),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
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
                                              color: AppColors.primaryDarkColor,
                                            ),
                                          )
                                        : const Icon(Icons.refresh_rounded,
                                            size: 14,
                                            color: AppColors.primaryDarkColor),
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
                          'Mostralo in segreteria o agli uffici competenti.\nSi aggiorna ogni 60 secondi.',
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
                            'SEC $_codiceSicurezza  ·  ↻ $minuti:$secondi',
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
                            side: const BorderSide(color: AppColors.lineColor),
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
                const SizedBox(height: 150),
              ],
            ),
          ),
        ],
      ),
    );
  }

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
                (valore == null || valore.trim().isEmpty) ? '—' : valore.trim(),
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
