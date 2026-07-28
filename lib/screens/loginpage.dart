import 'dart:async';
import 'dart:math';
import 'package:appuniparthenope/core/secure_credentials_store.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/widget/custom_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../app_localizations.dart';
import '../main.dart';
import '../widget/student_design.dart';
import '../widget/wave_widget.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final LocalAuthentication _localAuthentication = LocalAuthentication();

  final List<String> universityImages = [
    'assets/university/uni_monte.jpg',
    'assets/university/uni_cdn.png',
    'assets/university/uni_centrale.png',
    'assets/university/uni_medina.jpeg',
    'assets/university/uni_nola.jpeg',
    'assets/university/uni_villadoria.jpeg',
    'assets/university/caroselloSedi/SedeC2.png',
    'assets/university/caroselloSedi/SedeC3.png',
    'assets/university/caroselloSedi/SedeCD2.png',
    'assets/university/caroselloSedi/SedeCD3.png',
    'assets/university/caroselloSedi/SedeCD4.png',
    'assets/university/caroselloSedi/SedePaca2.png',
    'assets/university/caroselloSedi/SedePaca3.png',
    'assets/university/caroselloSedi/SedeVDA1.png',
    'assets/university/caroselloSedi/SedeVDA2.png',
    'assets/university/caroselloSedi/SedeVDA3.png',
  ];

  late String currentImage;
  Timer? _timer;
  bool _biometricAvailable = false; // il DEVICE supporta Face ID/Touch ID
  bool _biometricEnabled = false; // l'utente lo ha attivato in quest'app
  BiometricType? _biometricType;
  bool _loading = false;
  bool _rememberMe = false; // Variabile per il salvataggio delle credenziali
  bool _obscurePassword = true; // Variabile per la visibilità della password
  bool _authInProgress = false;
  // Impostato quando l'utente sceglie esplicitamente "Accedi con la
  // password" dopo un Face ID annullato/fallito: il tap successivo sul
  // bottone principale salta la biometria una volta sola, invece di
  // ripresentarla in loop senza via d'uscita.
  bool _bypassBiometricOnce = false;

  @override
  void initState() {
    super.initState();
    currentImage = universityImages[Random().nextInt(universityImages.length)];
    // Lasciamo respirare il primo frame prima di attività non critiche.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startBackgroundLoginUiTasks();
    });
  }

  void _startBackgroundLoginUiTasks() {
    if (!mounted) return;

    _timer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (!mounted) return;
      setState(() {
        currentImage =
            universityImages[Random().nextInt(universityImages.length)];
      });
    });

    _loadSavedCredentials();
    _checkBiometricAvailability();
  }

  Future<void> _loadSavedCredentials() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('rememberMe') ?? false;
    final saved = rememberMe ? await SecureCredentialsStore.read() : null;
    final biometricEnabled = await SecureCredentialsStore.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _usernameController.text = saved?.username ?? '';
      _passwordController.text = saved?.password ?? '';
      _rememberMe = rememberMe;
      _biometricEnabled = biometricEnabled;
    });
  }

  Future<void> _checkBiometricAvailability() async {
    try {
      final canCheckBiometrics = await _localAuthentication.canCheckBiometrics;
      final isDeviceSupported = await _localAuthentication.isDeviceSupported();
      if (!mounted) return;
      if (canCheckBiometrics || isDeviceSupported) {
        final availableBiometrics =
            await _localAuthentication.getAvailableBiometrics();
        if (!mounted) return;
        if (availableBiometrics.isNotEmpty) {
          setState(() {
            _biometricAvailable = true;
            _biometricType = _preferredBiometricType(availableBiometrics);
          });
        } else {
          setState(() {
            _biometricAvailable = false;
            _biometricType = null;
          });
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _biometricAvailable = false;
        _biometricType = null;
      });
    }
  }

  BiometricType _preferredBiometricType(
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

  /// Prima si guardava solo se i campi erano vuoti: con "ricorda
  /// credenziali" attivo i campi arrivano già precompilati, quindi il
  /// bottone "Accedi" saltava del tutto Face ID/Touch ID e faceva login
  /// diretto con la password salvata — vanificando la protezione
  /// biometrica proprio nel caso più comune. Ora dipende solo dal vero
  /// stato: capacità del device + attivazione esplicita dell'utente.
  bool get _shouldUseBiometricLoginShortcut {
    if (_bypassBiometricOnce) return false;
    return _biometricAvailable && _biometricEnabled;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _authenticateBiometric() async {
    if (_authInProgress) return;
    final saved = await SecureCredentialsStore.readBiometricCredentials();
    final String? savedUsername = saved?.username;
    final String? savedPassword = saved?.password;

    if (!mounted) return;

    if (savedUsername == null || savedPassword == null) {
      // Store biometrico vuoto ma il flag "attivo" era rimasto true (es.
      // disinstallazione/reinstallazione con Keychain iOS sopravvissuto in
      // modo incoerente): disattiviamo e facciamo cadere sui campi manuali
      // invece di un vicolo cieco che si ripete ad ogni tap.
      await SecureCredentialsStore.setBiometricEnabled(false);
      if (!mounted) return;
      setState(() => _biometricEnabled = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            backgroundColor: AppColors.detailsColor,
            content: Text(
              AppLocalizations.of(context).translate('no_bioauth_saved'),
            )),
      );
      return;
    }

    setState(() {
      _loading = true; // Mostra il dialogo di caricamento
      _authInProgress = true;
    });

    bool authenticated = false;
    try {
      authenticated = await _localAuthentication.authenticate(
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
      _loading = false; // Nascondi il dialogo di caricamento
      _authInProgress = false;
    });

    if (authenticated) {
      _usernameController.text = savedUsername;
      _passwordController.text = savedPassword;
      _login();
    }
  }

  Future<void> _login() async {
    final String username = _usernameController.text;
    final String password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.detailsColor,
          content: Text(
              AppLocalizations.of(context).translate('insert_credentials')),
        ),
      );
      return;
    }

    setState(() {
      _loading = true; // Mostra il dialogo di caricamento
    });

    await AuthUtilsFunction.authUser(context, username, password);

    if (!mounted) return;

    setState(() {
      _loading = false; // Nascondi il dialogo di caricamento
    });

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await SecureCredentialsStore.save(username: username, password: password);
    } else {
      await SecureCredentialsStore.clear();
    }
    await prefs.setBool('rememberMe', _rememberMe);
  }

  Future<void> _handlePrimaryLoginAction() async {
    if (_shouldUseBiometricLoginShortcut) {
      await _authenticateBiometric();
      return;
    }
    await _login();
  }

  Widget? _buildPrimaryLoginIcon() {
    if (!_biometricAvailable || !_biometricEnabled) return null;

    final isFaceBiometric = _biometricType == BiometricType.face;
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

  // Larghezza di riferimento del mockup HTML: 390px di frame meno i 22px di
  // margine per lato della login-card. Su schermi piu grandi il contenuto
  // resta di questa larghezza e viene centrato, come nel mockup.
  static const double _larghezzaContenuto = 346;

  @override
  Widget build(BuildContext context) {
    // Il mockup e disegnato su un frame di 390x844 senza ingrandimento dei
    // testi: withClampedTextScaling blocca il fattore di scala a 1 cosi le
    // proporzioni restano identiche anche se in iOS e attivo il testo grande.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.0,
      child: _contenuto(context),
    );
  }

  /// Struttura della schermata: intestazione azzurra in alto e foglio bianco
  /// a tutta larghezza con gli angoli superiori arrotondati. Sopra a tutto,
  /// quando _loading e true, compare l'overlay di attesa.
  Widget _contenuto(BuildContext context) {
    final double altezzaSchermo = MediaQuery.of(context).size.height;
    final double altezzaIntestazione =
        min(272.0, max(214.0, altezzaSchermo * 0.28));

    return StudentFrame(
      backgroundColor: Colors.white,
      child: Stack(
        children: [
          Column(
            children: [
              _IntestazioneLogin(altezza: altezzaIntestazione),
              // Foglio bianco: nessun margine laterale (come nel mockup) e
              // risalita di 20px per incastrarsi sotto l'intestazione.
              Expanded(
                child: Transform.translate(
                  offset: const Offset(0, -20),
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(26)),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(24, 26, 24, 10),
                            children: [
                              _campoTesto(
                                controller: _usernameController,
                                icona: Icons.person_outline_rounded,
                                segnaposto: 'Nome utente',
                                evidenziato: true,
                              ),
                              const SizedBox(height: 14),
                              _campoTesto(
                                controller: _passwordController,
                                icona: Icons.lock_outline_rounded,
                                segnaposto: 'Password',
                                password: true,
                              ),
                              const SizedBox(height: 16),
                              _rigaRicordaCredenziali(),
                              const SizedBox(height: 18),
                              _bottoneAccedi(),
                              if (_shouldUseBiometricLoginShortcut)
                                _linkAccediConPassword(),
                              const SizedBox(height: 20),
                              _divisoreOspite(),
                              const SizedBox(height: 16),
                              _cardServiziOspite(),
                            ],
                          ),
                        ),
                        // Firma applicazione ancorata in fondo al foglio.
                        const Padding(
                          padding: EdgeInsets.only(top: 2, bottom: 0),
                          child: Text(
                            'app@Uniparthenope',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.inkFaint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_loading) _overlayCaricamento(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Blocchi del form
  // ---------------------------------------------------------------------------

  /// Campo di testo alto 52 con pastiglia icona 34x34 e raggio 14.
  /// [evidenziato] disegna il bordo azzurro del campo nome utente,
  /// [password] aggiunge l'occhio mostra/nascondi.
  Widget _campoTesto({
    required TextEditingController controller,
    required IconData icona,
    required String segnaposto,
    bool password = false,
    bool evidenziato = false,
  }) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: evidenziato ? Colors.white : const Color(0xFFF4F7FA),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: evidenziato
              ? AppColors.primaryColor.withValues(alpha: .5)
              : const Color(0xFFEDF1F5),
          width: 1.3,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryPaleColor,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icona, size: 20, color: AppColors.primaryDarkColor),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: password && _obscurePassword,
              keyboardType: TextInputType.text,
              textCapitalization: password
                  ? TextCapitalization.none
                  : TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkColor,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                hintText: segnaposto,
                hintStyle: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
          ),
          if (password)
            GestureDetector(
              onTap: () => setState(() => _obscurePassword = !_obscurePassword),
              child: Padding(
                padding: const EdgeInsets.only(left: 6, right: 3),
                child: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 21,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Riga con la spunta "Ricorda credenziali" e, a destra, il link
  /// "Password?" verso il reset delle credenziali di ateneo.
  Widget _rigaRicordaCredenziali() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => setState(() => _rememberMe = !_rememberMe),
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color:
                  _rememberMe ? AppColors.primaryDarkColor : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: _rememberMe
                    ? AppColors.primaryDarkColor
                    : AppColors.inkFaint,
                width: 1.4,
              ),
            ),
            child: _rememberMe
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : null,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Ricorda credenziali',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => launchUrl(
            Uri.parse('https://passwordreset.microsoftonline.com'),
            mode: LaunchMode.externalApplication,
          ),
          child: const Text(
            'Password?',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDarkColor,
            ),
          ),
        ),
      ],
    );
  }

  /// Pulsante principale alto 54 con sfumatura orizzontale.
  /// Se i campi sono vuoti e la biometria e disponibile, mostra l'icona
  /// Face ID / impronta e avvia lo sblocco biometrico.
  Widget _bottoneAccedi() {
    final Widget? iconaBiometrica = _buildPrimaryLoginIcon();
    final bool usaBiometria =
        _shouldUseBiometricLoginShortcut && iconaBiometrica != null;

    return GestureDetector(
      onTap: _loading ? null : _handlePrimaryLoginAction,
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [AppColors.primaryDarkColor, AppColors.primaryColor],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDarkColor.withValues(alpha: .34),
              blurRadius: 20,
              spreadRadius: -9,
              offset: const Offset(0, 11),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (usaBiometria)
              iconaBiometrica
            else
              const Padding(
                padding: EdgeInsets.only(right: 9),
                child: Icon(Icons.login_rounded, size: 21, color: Colors.white),
              ),
            Text(
              'Accedi',
              style: displayStyle(
                size: 18,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Via d'uscita quando Face ID/Touch ID è attivo ma l'utente preferisce
  /// (o deve, es. dopo un annullamento) accedere con la password: senza
  /// questo link il bottone principale richiamerebbe sempre la biometria,
  /// senza alcun modo di procedere manualmente.
  Widget _linkAccediConPassword() {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Center(
        child: GestureDetector(
          onTap: _loading
              ? null
              : () => setState(() => _bypassBiometricOnce = true),
          child: const Text(
            'Accedi con la password',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDarkColor,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    );
  }

  /// Separatore tra area riservata e area pubblica.
  Widget _divisoreOspite() {
    return Row(
      children: const [
        Expanded(child: Divider(height: 1, color: AppColors.lineColor)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'OPPURE ENTRA COME OSPITE',
            style: TextStyle(
              fontSize: 9.5,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.inkFaint,
            ),
          ),
        ),
        Expanded(child: Divider(height: 1, color: AppColors.lineColor)),
      ],
    );
  }

  /// Card verde dell'area pubblica: intestazione con freccia e quattro
  /// scorciatoie affiancate (larghezza uguale, nessuno scorrimento).
  /// Tutte le voci aprono /homeGuest, che non richiede il login.
  Widget _cardServiziOspite() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sageSoftColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/homeGuest'),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.account_balance_outlined,
                      size: 19, color: AppColors.sageColor),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Servizi universitari',
                        style: displayStyle(
                          size: 14.5,
                          weight: FontWeight.w700,
                          color: AppColors.sageColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Sedi, contatti e info · senza login',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    size: 19, color: AppColors.sageColor),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              _tileServizio(Icons.place_outlined, 'Sedi'),
              const SizedBox(width: 7),
              _tileServizio(Icons.menu_book_outlined, 'Corsi'),
              const SizedBox(width: 7),
              _tileServizio(Icons.call_outlined, 'Contatti'),
              const SizedBox(width: 7),
              _tileServizio(Icons.schedule_outlined, 'Segreteria'),
            ],
          ),
        ],
      ),
    );
  }

  /// Singola scorciatoia bianca dentro la card verde. Il testo si adatta
  /// alla larghezza disponibile per non venire mai troncato.
  Widget _tileServizio(IconData icona, String etichetta) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(context, '/homeGuest'),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.primaryPaleColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icona, size: 17, color: AppColors.primaryDarkColor),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  etichetta,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDarkColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Velo scuro con finestrella centrale mostrato durante il login.
  Widget _overlayCaricamento() {
    return Positioned.fill(
      child: Container(
        color: const Color(0xCC1C2B45),
        alignment: Alignment.center,
        child: Container(
          width: 210,
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: studentShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppColors.primaryColor),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Accesso in corso…',
                style: displayStyle(size: 14, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              const Text(
                'Attendi qualche istante',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Intestazione azzurra della schermata di login: sfumatura diagonale,
/// alone luminoso, skyline in filigrana, logo dell'ateneo e testi centrati.
class _IntestazioneLogin extends StatelessWidget {
  final double altezza;

  const _IntestazioneLogin({required this.altezza});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: altezza,
      width: double.infinity,
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-0.6, -1),
                  end: Alignment(0.8, 1),
                  colors: [
                    AppColors.primaryDarkColor,
                    AppColors.primaryColor,
                  ],
                ),
              ),
            ),
          ),
          // Alone luminoso in alto a destra.
          Positioned(
            right: -60,
            top: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: .12),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          // Skyline in filigrana appoggiato al bordo inferiore.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 104,
            child: Opacity(
              opacity: .12,
              child: CustomPaint(painter: StudentSkylinePainter()),
            ),
          ),
          // Logo e testi centrati: Positioned.fill fa occupare al blocco
          // tutta l'intestazione, altrimenti il contenuto resterebbe
          // ancorato in alto a sinistra.
          Positioned.fill(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo ufficiale bianco: il padding ridotto lo fa arrivare
                    // quasi a filo del cerchio, come nel mockup.
                    Container(
                      width: 74,
                      height: 74,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .55),
                          width: 1.4,
                        ),
                      ),
                      child: Image.asset(
                        'assets/logoWhite.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'UNIVERSITÀ DEGLI STUDI DI NAPOLI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: .88),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Parthenope',
                      textAlign: TextAlign.center,
                      style: displayStyle(
                        size: 26,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Accedi con le credenziali di ateneo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: .75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
