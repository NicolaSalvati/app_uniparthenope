import 'dart:async';

import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_localizations.dart';
import '../controller/auth_controller.dart';
import '../model/user_data_login.dart';
import 'schermata_caricamento.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  // Controller dei due campi del modulo.
  final TextEditingController _controllerNomeUtente = TextEditingController();
  final TextEditingController _controllerPassword = TextEditingController();
  final LocalAuthentication _autenticazioneLocale = LocalAuthentication();

  bool _biometriaDisponibile = false;
  BiometricType? _tipoBiometria;
  bool _caricamento = false;
  bool _ricordaCredenziali = false; // Indica se salvare le credenziali
  bool _nascondiPassword = true; // Nasconde la password nel campo di testo
  bool _autenticazioneInCorso = false;

  // Se valorizzato, i campi mostrano i bordi rossi e questo messaggio
  // (niente popup: piu professionale).
  String? _messaggioErrore;

  // Valori precedenti dei campi: servono a riconoscere il riempimento
  // automatico delle credenziali (piu caratteri inseriti in un colpo solo).
  String _valorePrecedenteNomeUtente = '';
  String _valorePrecedentePassword = '';

  // All'avvio carichiamo le preferenze e controlliamo la biometria.
  @override
  void initState() {
    super.initState();
    // Chiude da sola la tastiera quando username e password vengono
    // riempiti automaticamente con le credenziali memorizzate.
    _controllerNomeUtente.addListener(_chiudiTastieraDopoRiempimento);
    _controllerPassword.addListener(_chiudiTastieraDopoRiempimento);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _caricaCredenzialiSalvate();
      _controllaDisponibilitaBiometria();
    });
  }

  // Recupera username e password salvati dalla versione esistente dell'app.
  // In una fase successiva la password andrà spostata in flutter_secure_storage.
  Future<void> _caricaCredenzialiSalvate() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _controllerNomeUtente.text = prefs.getString('username') ?? '';
      _controllerPassword.text = prefs.getString('password') ?? '';
      _ricordaCredenziali = prefs.getBool('rememberMe') ?? false;
    });
  }

  /// Quando i campi vengono compilati dal riempimento automatico
  /// (credenziali memorizzate), la tastiera si chiude in automatico.
  /// La digitazione manuale (un carattere alla volta) non viene toccata.
  void _chiudiTastieraDopoRiempimento() {
    final nome = _controllerNomeUtente.text;
    final password = _controllerPassword.text;
    final riempimentoAutomatico =
        (nome.length - _valorePrecedenteNomeUtente.length) > 1 ||
            (password.length - _valorePrecedentePassword.length) > 1;
    _valorePrecedenteNomeUtente = nome;
    _valorePrecedentePassword = password;
    if (riempimentoAutomatico && nome.isNotEmpty && password.isNotEmpty) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  // Verifica se Face ID o impronta digitale sono disponibili.
  Future<void> _controllaDisponibilitaBiometria() async {
    try {
      final canCheckBiometrics = await _autenticazioneLocale.canCheckBiometrics;
      final isDeviceSupported = await _autenticazioneLocale.isDeviceSupported();
      if (!mounted) return;
      if (canCheckBiometrics || isDeviceSupported) {
        final availableBiometrics =
            await _autenticazioneLocale.getAvailableBiometrics();
        if (!mounted) return;
        if (availableBiometrics.isNotEmpty) {
          setState(() {
            _biometriaDisponibile = true;
            _tipoBiometria = _scegliTipoBiometria(availableBiometrics);
          });
        } else {
          setState(() {
            _biometriaDisponibile = false;
            _tipoBiometria = null;
          });
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _biometriaDisponibile = false;
        _tipoBiometria = null;
      });
    }
  }

  BiometricType _scegliTipoBiometria(
      List<BiometricType> availableBiometrics) {
    if (availableBiometrics.contains(BiometricType.face)) {
      return BiometricType.face;
    }
    if (availableBiometrics.contains(BiometricType.fingerprint)) {
      return BiometricType.fingerprint;
    }
    if (availableBiometrics.contains(BiometricType.strong)) {
      return BiometricType.strong;
    }
    if (availableBiometrics.contains(BiometricType.weak)) {
      return BiometricType.weak;
    }
    return availableBiometrics.first;
  }

  bool get _deveUsareAccessoBiometrico {
    if (!_biometriaDisponibile) return false;
    final username = _controllerNomeUtente.text.trim();
    final password = _controllerPassword.text;
    return username.isEmpty && password.isEmpty;
  }

  @override
  void dispose() {
    _controllerNomeUtente.dispose();
    _controllerPassword.dispose();
    super.dispose();
  }

  // Chiede il riconoscimento biometrico e, se valido, esegue il login.
  Future<void> _autenticaConBiometria() async {
    if (_autenticazioneInCorso) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? savedUsername = prefs.getString('username');
    final String? savedPassword = prefs.getString('password');

    if (!mounted) return;

    if (savedUsername == null || savedPassword == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            backgroundColor: _oroIstituzionale,
            content: Text(
              AppLocalizations.of(context).translate('no_bioauth_saved'),
            )),
      );
      return;
    }

    setState(() {
      _caricamento = true; // Disabilita il pulsante durante la richiesta
      _autenticazioneInCorso = true;
    });

    bool authenticated = false;
    try {
      authenticated = await _autenticazioneLocale.authenticate(
        localizedReason: 'Please authenticate to login',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
        sensitiveTransaction: true,
      );
    } on PlatformException catch (_) {
      authenticated = false;
    } catch (_) {
      authenticated = false;
    }

    if (!mounted) return;

    setState(() {
      _caricamento = false; // Riabilita il pulsante al termine della richiesta
      _autenticazioneInCorso = false;
    });

    if (authenticated) {
      _controllerNomeUtente.text = savedUsername;
      _controllerPassword.text = savedPassword;
      _eseguiAccesso();
    }
  }

  // Controlla i campi e richiama il servizio di autenticazione già esistente.
  Future<void> _eseguiAccesso() async {
    final String username = _controllerNomeUtente.text;
    final String password = _controllerPassword.text;

    if (username.isEmpty || password.isEmpty) {
      // Niente popup: bordi rossi sui campi e breve messaggio.
      setState(() {
        _messaggioErrore = 'Inserisci nome utente e password';
      });
      return;
    }

    setState(() {
      _caricamento = true; // Disabilita il pulsante durante la richiesta
      _messaggioErrore = null; // Toglie eventuali bordi rossi precedenti
    });

    // Salva o rimuove le credenziali secondo la scelta dell'utente.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (_ricordaCredenziali) {
      await prefs.setString('username', username);
      await prefs.setString('password', password);
    } else {
      await prefs.remove('username');
      await prefs.remove('password');
    }
    await prefs.setBool('rememberMe', _ricordaCredenziali);

    if (!mounted) return;

    // Verifica SUBITO le credenziali sul server restando su questa
    // schermata: se sono sbagliate niente cambio di pagina, solo i bordi
    // rossi sui campi.
    UserInfo? utente;
    try {
      utente = await AuthController().authUser(context, username, password);
    } catch (_) {
      utente = null;
    }

    if (!mounted) return;

    if (utente == null) {
      setState(() {
        _caricamento = false;
        _messaggioErrore = 'Nome utente o password errati';
      });
      return;
    }

    // Copia non annullabile: il compilatore non "promuove" il tipo
    // UserInfo? dentro la funzione builder qui sotto.
    final UserInfo utenteVerificato = utente;

    // Credenziali corrette: la schermata di caricamento prepara il resto
    // dell'app (profilo, immagine) e porta alla home.
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SchermataCaricamento(
          utente: utenteVerificato,
          password: password,
        ),
      ),
    );

    if (!mounted) return;

    setState(() {
      _caricamento = false; // Riabilita il pulsante al ritorno sul login
    });
  }

  // Decide se usare la biometria oppure username e password.
  Future<void> _gestisciPulsanteAccesso() async {
    if (_deveUsareAccessoBiometrico) {
      await _autenticaConBiometria();
      return;
    }
    await _eseguiAccesso();
  }

  Widget? _creaIconaBiometrica() {
    if (!_biometriaDisponibile) return null;

    final isFaceBiometric = _tipoBiometria == BiometricType.face;
    final iconPath = isFaceBiometric
        ? 'assets/icon/faceid.png'
        : 'assets/icon/fingerprint.png';

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Image.asset(
        iconPath,
        width: 22,
        height: 22,
        color: Colors.white,
      ),
    );
  }

  static const Color _bluIstituzionale = Color(0xFF073A73);
  static const Color _oroIstituzionale = Color(0xFFC3A356);
  static const Color _sfondoPagina = Color(0xFFF7FAFC);
  static const Color _testoSecondario = Color(0xFF697483);

  // Costruisce la nuova schermata di accesso.
  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final primaryLoginIcon = _creaIconaBiometrica();

    return Scaffold(
      backgroundColor: _sfondoPagina,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const Positioned.fill(
            child: ColoredBox(color: _sfondoPagina),
          ),
          // Logo trasparente usato come filigrana in alto a destra.
          Positioned(
            top: -42,
            right: -62,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.035,
                child: Image.asset(
                  'assets/logo.png',
                  width: 280,
                  height: 280,
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Altezza della fascia fotografica calcolata in proporzione
                // allo spazio verticale disponibile: l'intera schermata
                // resta visibile senza necessità di scorrimento.
                final double altezzaFoto =
                    (constraints.maxHeight * 0.24).clamp(150.0, 210.0);

                return SingleChildScrollView(
                  // La schermata di accesso e' ferma: lo scorrimento si
                  // attiva solo quando la tastiera riduce lo spazio e il
                  // contenuto non entra piu' interamente nello schermo.
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      // Il modulo resta in alto e la fotografia viene
                      // ancorata al bordo inferiore della schermata.
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Parte centrale: logo, titoli, campi e pulsante.
                        Padding(
                          // Margine superiore ampio (l'originale era 16):
                          // tutto il contenuto parte ben piu in basso; grazie
                          // ai pulsanti compatti la fotografia e la fascia blu
                          // restano comunque visibili in fondo.
                          padding: const EdgeInsets.fromLTRB(30, 80, 30, 16),
                          // AutofillGroup: fa compilare insieme nome utente e
                          // password quando si scelgono i dati memorizzati.
                          child: AutofillGroup(
                            child: Column(
                            children: [
                              Image.asset(
                                'assets/logo.png',
                                width: 72,
                                height: 72,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 10),
                              const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'UNIPARTHENOPE',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _bluIstituzionale,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                    fontFamily: 'serif',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Università degli Studi di Napoli Parthenope',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _testoSecondario,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: 72,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: _oroIstituzionale,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Accedi al tuo account',
                                style: TextStyle(
                                  color: _testoSecondario,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _controllerNomeUtente,
                                onChanged: _azzeraErrore,
                                cursorColor: _bluIstituzionale,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.username],
                                decoration: _creaDecorazioneCampo(
                                  hint: localizations.translate('username'),
                                  prefixIcon: Icons.person_outline_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _controllerPassword,
                                onChanged: _azzeraErrore,
                                obscureText: _nascondiPassword,
                                cursorColor: _bluIstituzionale,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) =>
                                    _gestisciPulsanteAccesso(),
                                decoration: _creaDecorazioneCampo(
                                  hint: 'Password',
                                  prefixIcon: Icons.lock_outline_rounded,
                                  suffixIcon: IconButton(
                                    tooltip: _nascondiPassword
                                        ? 'Mostra password'
                                        : 'Nascondi password',
                                    onPressed: () {
                                      setState(() {
                                        _nascondiPassword = !_nascondiPassword;
                                      });
                                    },
                                    icon: Icon(
                                      _nascondiPassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: const Color(0xFF667A92),
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                              // Messaggio di errore sotto i campi.
                              if (_messaggioErrore != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.error_outline_rounded,
                                        color: Color(0xFFB21F1F),
                                        size: 17,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          _messaggioErrore!,
                                          style: const TextStyle(
                                            color: Color(0xFFB21F1F),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _apriRecuperoPassword,
                                  style: TextButton.styleFrom(
                                    foregroundColor: _bluIstituzionale,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 0,
                                      vertical: 8,
                                    ),
                                  ),
                                  child: Text(
                                    localizations.translate('resetpsw'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _caricamento
                                      ? null
                                      : _gestisciPulsanteAccesso,
                                  style: ElevatedButton.styleFrom(
                                    elevation: 5,
                                    shadowColor:
                                        _bluIstituzionale.withValues(alpha: 0.28),
                                    backgroundColor: _bluIstituzionale,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        _bluIstituzionale.withValues(alpha: 0.62),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  // Durante la verifica delle credenziali il
                                  // pulsante mostra una piccola rotellina.
                                  child: _caricamento
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.6,
                                          ),
                                        )
                                      : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (primaryLoginIcon != null)
                                        primaryLoginIcon,
                                      Text(
                                        localizations
                                            .translate('login')
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Accesso rapido ai servizi dell'Ateneo senza
                              // login: apre la pagina gia esistente HomeGuest.
                              // Bianco con bordo oro: professionale e ben
                              // distinto dal pulsante ACCEDI blu.
                              SizedBox(
                                width: double.infinity,
                                height: 44,
                                child: OutlinedButton(
                                  onPressed: _apriServiziUniversitari,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor:
                                        const Color(0xFF8A6D2F),
                                    side: const BorderSide(
                                      color: _oroIstituzionale,
                                      width: 1.6,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.account_balance_outlined,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'SERVIZI UNIVERSITARI',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            ),
                          ),
                        ),
                        // Fotografia dell'università e fascia blu inferiore.
                        _SezioneInferioreUniversita(altezza: altezzaFoto),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Toglie i bordi rossi appena l'utente modifica i campi.
  void _azzeraErrore(String _) {
    if (_messaggioErrore != null) {
      setState(() => _messaggioErrore = null);
    }
  }

  // Porta alla pagina "Visita i servizi dell'universita" (gia esistente
  // nell'app), senza bisogno di accedere.
  void _apriServiziUniversitari() {
    Navigator.pushReplacementNamed(context, '/homeGuest');
  }

  // Apre nel browser la pagina Microsoft per recuperare la password.
  Future<void> _apriRecuperoPassword() async {
    final uri = Uri.parse('https://passwordreset.microsoftonline.com');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossibile aprire il recupero password.')),
    );
  }

  // Stile condiviso dai campi username e password.
  InputDecoration _creaDecorazioneCampo({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(Color color, {double width = 1.2}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: _bluIstituzionale,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(prefixIcon, color: _bluIstituzionale, size: 22),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.78),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      // Con credenziali mancanti o errate i bordi diventano rossi.
      enabledBorder: border(
        _messaggioErrore != null
            ? const Color(0xFFB21F1F)
            : const Color(0xFFC8D3DC),
      ),
      focusedBorder: border(
        _messaggioErrore != null ? const Color(0xFFB21F1F) : _bluIstituzionale,
        width: 1.6,
      ),
      errorBorder: border(const Color(0xFFB21F1F)),
      focusedErrorBorder: border(const Color(0xFFB21F1F), width: 1.6),
    );
  }
}

// Disegna la fotografia inferiore con la fascia blu e il copyright.
class _SezioneInferioreUniversita extends StatelessWidget {
  const _SezioneInferioreUniversita({required this.altezza});

  /// Altezza complessiva della sezione, calcolata dal layout superiore
  /// in base allo spazio verticale effettivamente disponibile.
  final double altezza;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: altezza,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) {
                return const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black,
                    Colors.black,
                  ],
                  stops: [0.0, 0.24, 1.0],
                ).createShader(bounds);
              },
              // Carosello delle sedi: cambia fotografia ogni 2 secondi.
              child: const _CaroselloFotoUniversita(),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 58,
            child: ClipPath(
              clipper: _RitaglioOndaInferiore(),
              child: const ColoredBox(
                color: _LoginFormState._bluIstituzionale,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 26, 16, 6),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Text(
                      '© app@Uniparthenope',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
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

// Crea la curva superiore della fascia blu.
class _RitaglioOndaInferiore extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 16)
      ..quadraticBezierTo(size.width * 0.48, 44, size.width, 6)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Fa scorrere le fotografie delle sedi dell'Ateneo, una ogni 2 secondi,
// con una dissolvenza morbida tra un'immagine e la successiva.
class _CaroselloFotoUniversita extends StatefulWidget {
  const _CaroselloFotoUniversita();

  /// Fotografie delle sedi mostrate a rotazione: sono tutte quelle gia
  /// presenti negli asset del progetto (assets/university/caroselloSedi).
  static const List<String> _foto = [
    // Sede Centrale
    'assets/university/caroselloSedi/SedeC1.jpg',
    'assets/university/caroselloSedi/SedeC2.jpg',
    'assets/university/caroselloSedi/SedeC3.jpg',
    'assets/university/caroselloSedi/SedeC4.jpg',
    'assets/university/caroselloSedi/SedeC5.jpg',
    'assets/university/caroselloSedi/SedeC6.jpg',
    // Centro Direzionale
    'assets/university/caroselloSedi/SedeCD0.jpg',
    'assets/university/caroselloSedi/SedeCD1.jpg',
    'assets/university/caroselloSedi/SedeCD2.jpg',
    'assets/university/caroselloSedi/SedeCD3.jpg',
    'assets/university/caroselloSedi/SedeCD4.jpg',
    'assets/university/caroselloSedi/SedeCD5.jpg',
    'assets/university/caroselloSedi/SedeCD6.jpg',
    'assets/university/caroselloSedi/SedeCD7.jpg',
    'assets/university/caroselloSedi/SedeCD8.jpg',
    // Via Medina
    'assets/university/caroselloSedi/SedeMed0.jpg',
    'assets/university/caroselloSedi/SedeMed1.jpg',
    // Palazzo Pacanowski
    'assets/university/caroselloSedi/SedePaca0.jpg',
    'assets/university/caroselloSedi/SedePaca1.jpg',
    'assets/university/caroselloSedi/SedePaca2.jpg',
    'assets/university/caroselloSedi/SedePaca3.jpg',
    'assets/university/caroselloSedi/SedePaca4.jpg',
    'assets/university/caroselloSedi/SedePaca5.jpg',
    'assets/university/caroselloSedi/SedePaca6.jpg',
    // Villa Doria d'Angri
    'assets/university/caroselloSedi/SedeVDA0.jpg',
    'assets/university/caroselloSedi/SedeVDA1.jpg',
    'assets/university/caroselloSedi/SedeVDA2.jpg',
    'assets/university/caroselloSedi/SedeVDA3.jpg',
    'assets/university/caroselloSedi/SedeVDA4.jpg',
    'assets/university/caroselloSedi/SedeVDA5.jpg',
    'assets/university/caroselloSedi/SedeVDA6.jpg',
  ];

  @override
  State<_CaroselloFotoUniversita> createState() =>
      _CaroselloFotoUniversitaState();
}

class _CaroselloFotoUniversitaState extends State<_CaroselloFotoUniversita> {
  /// Ogni quanto cambia la fotografia.
  static const Duration _intervallo = Duration(seconds: 5);

  int _indice = 0;
  Timer? _temporizzatore;

  @override
  void initState() {
    super.initState();
    // Cambia fotografia a intervalli regolari.
    _temporizzatore = Timer.periodic(_intervallo, (_) {
      if (!mounted) return;
      setState(() {
        _indice = (_indice + 1) % _CaroselloFotoUniversita._foto.length;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Precarica tutte le fotografie: il cambio avviene senza scatti.
    for (final String percorso in _CaroselloFotoUniversita._foto) {
      precacheImage(AssetImage(percorso), context);
    }
  }

  @override
  void dispose() {
    _temporizzatore?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      // Dissolvenza tra la fotografia uscente e quella entrante.
      duration: const Duration(milliseconds: 600),
      child: Image.asset(
        _CaroselloFotoUniversita._foto[_indice],
        // La chiave dice ad AnimatedSwitcher che l'immagine e cambiata.
        key: ValueKey<int>(_indice),
        fit: BoxFit.cover,
        alignment: Alignment.center,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }
}
