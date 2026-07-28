import 'package:appuniparthenope/model/user_data_login.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/alert_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Schermata di caricamento mostrata SOLO dopo il login riuscito.
///
/// Le credenziali vengono verificate direttamente nella schermata di login:
/// qui si carica il resto dell'app (dati dell'utente, immagine del profilo)
/// mentre una barra dorata avanza fino al 100%, poi si entra nella home.
class SchermataCaricamento extends StatefulWidget {
  const SchermataCaricamento({
    super.key,
    required this.utente,
    required this.password,
  });

  /// Utente gia autenticato nella schermata di login.
  final UserInfo utente;

  /// Password usata dalle chiamate successive verso il server.
  final String password;

  @override
  State<SchermataCaricamento> createState() => _SchermataCaricamentoState();
}

class _SchermataCaricamentoState extends State<SchermataCaricamento>
    with TickerProviderStateMixin {
  // Colori istituzionali dell'app.
  static const Color _blu = Color(0xFF073A73);
  static const Color _bluChiaro = Color(0xFF0B4F9E);
  static const Color _bluScuro = Color(0xFF051F40);
  static const Color _oro = Color(0xFFC3A356);

  /// Anima il gradiente del fondale, che si muove lentamente.
  late final AnimationController _controlloreFondale;

  /// Anima la barra di caricamento (valore da 0.0 a 1.0).
  late final AnimationController _controlloreBarra;

  /// Messaggio mostrato sotto la barra.
  String _messaggio = 'Caricamento profilo studente\u2026';

  @override
  void initState() {
    super.initState();
    _controlloreFondale = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
    _controlloreBarra = AnimationController(vsync: this);

    // L'accesso parte appena la schermata \u00e8 visibile.
    WidgetsBinding.instance.addPostFrameCallback((_) => _avviaCaricamento());
  }

  @override
  void dispose() {
    _controlloreFondale.dispose();
    _controlloreBarra.dispose();
    super.dispose();
  }

  /// Porta la barra alla frazione indicata e aggiorna il messaggio.
  Future<void> _avanzaFinoA(double traguardo, String messaggio) {
    setState(() => _messaggio = messaggio);
    return _controlloreBarra.animateTo(
      traguardo,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
    );
  }

  /// Esegue i passi reali dell'accesso mentre la barra avanza.
  Future<void> _avviaCaricamento() async {
    // Le credenziali sono gia state verificate nella schermata di login:
    // qui si prepara soltanto il resto dell'app.
    final UserInfo utente = widget.utente;

    try {
      // 1) Salvataggio dei dati dell'utente nell'app.
      await _avanzaFinoA(0.35, 'Caricamento profilo studente\u2026');
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.setAuthenticatedUser(utente, widget.password);
      authProvider.setAuthToken(utente.authToken);
      if (utente.user.grpDes == 'Studenti') {
        authProvider.setSelectedCareer(utente.selectedCareer!);
      }

      // 2) Percorso accademico e prossimo appello: caricati gia qui,
      //    cosi la home dello studente appare pronta, senza attese a vista.
      if (utente.user.grpDes == 'Studenti') {
        await _avanzaFinoA(0.6, 'Caricamento carriera e appelli\u2026');
        if (!mounted) return;
        try {
          await Future.wait(<Future<void>>[
            StudentUtils.fetchDataAndUpdateStats(context, utente.user),
            StudentUtils.allReservationStudent(context, utente.user),
          ]);
        } catch (_) {
          // Se il precaricamento fallisce, la home riprova da sola.
        }
        if (!mounted) return;
      }

      // 3) Immagine del profilo mostrata nella home.
      _avanzaFinoA(0.85, "Caricamento dell'immagine del profilo\u2026");
      await AuthUtilsFunction.userImg(context);
      if (!mounted) return;

      // 4) Barra al 100% prima di entrare nell'app.
      await _avanzaFinoA(1.0, 'Preparazione della home\u2026');
      if (!mounted) return;

      // Navigazione alla home in base al ruolo dell'utente,
      // svuotando la pila delle schermate (login compreso).
      if (utente.user.grpDes == 'PTA') {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/homePTA', (route) => false);
      } else if (utente.user.grpDes == 'Ipot. Immatricolati' ||
          utente.user.grpDes == 'Preiscritti' ||
          utente.user.grpDes == 'Iscritti') {
        // Utente non ancora immatricolato: avviso e ritorno al login.
        await showDialog(
          context: context,
          builder: (BuildContext context) {
            return const CustomAlertDialog(
              title: 'Area Riservata Non Disponibile',
              content:
                  'Gentile utente, attualmente non puoi ancora accedere alla tua area personale. Non preoccuparti, non appena la tua immatricolazione sar\u00e0 completata, avrai accesso completo ai servizi. Grazie per la tua pazienza!',
              buttonText: 'OK',
              color: Colors.orange,
              icon: Icons.info_outline,
            );
          },
        );
        if (!mounted) return;
        Navigator.of(context).pop();
      } else {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/homePage', (route) => false);
      }
    } catch (_) {
      // Caricamento non riuscito: si torna al login.
      // Gli eventuali avvisi di errore sono gi\u00e0 stati mostrati.
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        // Ridisegna quando si muovono il fondale o la barra.
        animation: Listenable.merge([_controlloreFondale, _controlloreBarra]),
        builder: (BuildContext context, Widget? _) {
          final double spinta = _controlloreFondale.value;
          final double valore = _controlloreBarra.value;

          return Container(
            width: double.infinity,
            // Gradiente blu istituzionale in lento movimento.
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.lerp(
                  Alignment.topLeft,
                  Alignment.topRight,
                  spinta,
                )!,
                end: Alignment.lerp(
                  Alignment.bottomRight,
                  Alignment.bottomLeft,
                  spinta,
                )!,
                colors: const [_bluChiaro, _blu, _bluScuro],
              ),
            ),
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo bianco dell'Ateneo.
                  const Image(
                    image: AssetImage('assets/logoWhite.png'),
                    width: 150,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'UNIPARTHENOPE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 36),
                  // Barra di caricamento dorata.
                  Container(
                    width: 250,
                    height: 9,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: valore,
                      heightFactor: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_oro, Colors.white],
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Percentuale di avanzamento.
                  Text(
                    '${(valore * 100).round()}%',
                    style: const TextStyle(
                      color: _oro,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Messaggio del passo in corso.
                  Text(
                    _messaggio,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
