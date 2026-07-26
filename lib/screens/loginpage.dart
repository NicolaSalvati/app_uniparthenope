import 'dart:async';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/widget/redesign/skyline_painter.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_localizations.dart';
import '../app_routes.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final LocalAuthentication _localAuthentication = LocalAuthentication();

  Timer? _timer;
  bool _biometricAvailable = false;
  BiometricType? _biometricType;
  bool _loading = false;
  bool _rememberMe = false;
  bool _obscurePassword = true;
  bool _authInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startBackgroundLoginUiTasks();
    });
  }

  void _startBackgroundLoginUiTasks() {
    if (!mounted) return;
    _loadSavedCredentials();
    _checkBiometricAvailability();
  }

  Future<void> _loadSavedCredentials() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _usernameController.text = prefs.getString('username') ?? '';
      _passwordController.text = prefs.getString('password') ?? '';
      _rememberMe = prefs.getBool('rememberMe') ?? false;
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

  bool get _shouldUseBiometricLoginShortcut {
    if (!_biometricAvailable) return false;
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    return username.isEmpty && password.isEmpty;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _authenticateBiometric() async {
    if (_authInProgress) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? savedUsername = prefs.getString('username');
    final String? savedPassword = prefs.getString('password');

    if (!mounted) return;

    if (savedUsername == null || savedPassword == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: RColors.gold,
          content: Text(
            AppLocalizations.of(context).translate('no_bioauth_saved'),
          ),
        ),
      );
      return;
    }

    setState(() {
      _loading = true;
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
      _loading = false;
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
          backgroundColor: RColors.gold,
          content: Text(
              AppLocalizations.of(context).translate('insert_credentials')),
        ),
      );
      return;
    }

    // Chiude la tastiera prima di mostrare l'overlay a tutto schermo:
    // altrimenti lo Scaffold resta ridotto per lasciare spazio alla
    // tastiera e l'overlay non copre l'intera pagina.
    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
    });

    await AuthUtilsFunction.authUser(context, username, password);

    if (!mounted) return;

    setState(() {
      _loading = false;
    });

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString('username', username);
      await prefs.setString('password', password);
    } else {
      await prefs.remove('username');
      await prefs.remove('password');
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
    if (!_biometricAvailable) return null;
    final isFaceBiometric = _biometricType == BiometricType.face;
    final iconPath = isFaceBiometric
        ? 'assets/icon/faceid.png'
        : 'assets/icon/fingerprint.png';

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Image.asset(iconPath, width: 17, height: 17, color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final primaryLoginIcon = _buildPrimaryLoginIcon();

    return Scaffold(
      backgroundColor: RColors.parchment,
      // La tastiera non deve restringere lo Scaffold: il form scorre già
      // in un SingleChildScrollView, e l'overlay di caricamento a tutto
      // schermo deve coprire davvero l'intera pagina (con resize attivo
      // restava alto solo quanto lo spazio lasciato libero dalla
      // tastiera).
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                  // ---- login-hero ----
                  SizedBox(
                    height: 280,
                    width: double.infinity,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      decoration:
                          const BoxDecoration(gradient: RColors.heroGradient),
                      child: Stack(
                        children: [
                          const Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 110,
                            child: CustomPaint(
                              painter: SkylinePainter(opacity: 0.12),
                              size: Size(double.infinity, 110),
                            ),
                          ),
                          SafeArea(
                            bottom: false,
                            child: Column(
                              children: [
                                const SizedBox(height: 10),
                                Container(
                                  width: 74,
                                  height: 74,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: RColors.goldSoft,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Image.asset(
                                    'assets/logoWhite.png',
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Università degli Studi di Napoli'
                                      .toUpperCase(),
                                  textAlign: TextAlign.center,
                                  style: RText.sans(
                                    size: 10.5,
                                    weight: FontWeight.w700,
                                    color: Colors.white.withValues(alpha: 0.6),
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text('Parthenope', style: RText.heroTitle()),
                                const SizedBox(height: 4),
                                Text(
                                  'Accedi al tuo account',
                                  style: RText.sans(
                                    size: 11.5,
                                    color: Colors.white.withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ---- login-card ----
                  Container(
                    margin: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                    transform: Matrix4.translationValues(0, -26, 0),
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                    decoration: BoxDecoration(
                      color: RColors.card,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: RColors.shadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _RField(
                          controller: _usernameController,
                          hint: localizations.translate('username'),
                          icon: Icons.person_outline_rounded,
                        ),
                        const SizedBox(height: 14),
                        _RField(
                          controller: _passwordController,
                          hint: 'Password',
                          icon: Icons.lock_outline_rounded,
                          obscure: _obscurePassword,
                          trailing: IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: RColors.inkSoft,
                            ),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          onTap: () =>
                              setState(() => _rememberMe = !_rememberMe),
                          child: Row(
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                onChanged: (v) =>
                                    setState(() => _rememberMe = v ?? false),
                                activeColor: RColors.gold,
                                side: const BorderSide(
                                    color: RColors.line, width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              Text(
                                localizations.translate('rememberme'),
                                style: RText.sans(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: RColors.inkSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _handlePrimaryLoginAction,
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ).copyWith(
                              backgroundColor:
                                  const WidgetStatePropertyAll(Colors.transparent),
                            ),
                            child: Ink(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    RColors.azzurroDeep,
                                    RColors.azzurro
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x801B4D72),
                                    blurRadius: 22,
                                    offset: Offset(0, 12),
                                    spreadRadius: -10,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (primaryLoginIcon != null)
                                      primaryLoginIcon,
                                    Text(
                                      localizations.translate('login'),
                                      style: RText.sans(
                                        size: 14.5,
                                        weight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Center(
                          child: TextButton(
                            onPressed: () async {
                              final uri = Uri.parse(
                                  'https://passwordreset.microsoftonline.com');
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              }
                            },
                            child: Text(
                              localizations.translate('resetpsw'),
                              style: RText.sans(
                                size: 12.5,
                                weight: FontWeight.w700,
                                color: RColors.azzurroDeep,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.pushNamed(
                                context, AppRoutes.universityServices);
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: RColors.gold, width: 1.5),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.account_balance_rounded,
                                  size: 16, color: RColors.gold),
                              const SizedBox(width: 9),
                              Text(
                                'SERVIZI UNIVERSITARI',
                                style: RText.sans(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: RColors.gold,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            '© app@Uniparthenope',
                            style: RText.sans(
                              size: 10,
                              weight: FontWeight.w600,
                              color: RColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (_loading)
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(gradient: RColors.heroGradient),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 74,
                        height: 74,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: RColors.goldSoft, width: 1.5),
                        ),
                        child: Image.asset('assets/logoWhite.png',
                            color: Colors.white),
                      ),
                      const SizedBox(height: 26),
                      const SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(
                          color: RColors.gold,
                          strokeWidth: 2.6,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          AppLocalizations.of(context).translate('loading'),
                          textAlign: TextAlign.center,
                          style: RText.sans(
                              size: 13.5,
                              weight: FontWeight.w700,
                              color: Colors.white),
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

class _RField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? trailing;

  const _RField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
      decoration: BoxDecoration(
        color: RColors.parchment,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RColors.line, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: RColors.azzurroPale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 17, color: RColors.azzurroDeep),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              cursorColor: RColors.azzurroDeep,
              style: RText.sans(
                size: 13,
                weight: FontWeight.w600,
                color: RColors.ink,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: hint,
                hintStyle: RText.sans(
                  size: 13,
                  weight: FontWeight.w500,
                  color: const Color(0xFF9AA7B8),
                ),
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
