import 'dart:ui';

import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/core/secure_credentials_store.dart';
import 'package:appuniparthenope/core/service_locator.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/settings_provider.dart';
import 'package:appuniparthenope/service/notification_service.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

/// Blu del logo/navbar: fisso, uguale in chiaro e in scuro, perche' e' un
/// colore di marchio e non un colore di tema.
const Color kSettingsBlue = Color(0xFF5C97C2);

/// Bottone "ingranaggio" da mettere in alto a destra di una schermata.
/// Misura da solo la propria posizione sullo schermo e la passa al pannello,
/// che si apre proprio da li' scendendo verso il basso.
class SettingsButton extends StatefulWidget {
  const SettingsButton({super.key});

  @override
  State<SettingsButton> createState() => _SettingsButtonState();
}

class _SettingsButtonState extends State<SettingsButton> {
  // Deve sopravvivere ai rebuild: e' la chiave con cui si misura la
  // posizione reale del bottone sullo schermo.
  final GlobalKey _chiave = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _chiave,
      behavior: HitTestBehavior.opaque,
      onTap: () {
        final box = _chiave.currentContext?.findRenderObject() as RenderBox?;
        Rect? ancora;
        if (box != null && box.hasSize) {
          final origine = box.localToGlobal(Offset.zero);
          ancora = origine & box.size;
        }
        showSettingsPanel(context, anchor: ancora);
      },
      child: const SettingsGearIcon(),
    );
  }
}

/// La grafica del bottone, isolata: serve anche al pannello, che ne ridisegna
/// una copia nitida sopra lo sfondo sfocato in modo che l'ingranaggio non
/// sparisca mentre le impostazioni sono aperte.
class SettingsGearIcon extends StatelessWidget {
  final bool attivo;
  const SettingsGearIcon({super.key, this.attivo = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: attivo
            ? kSettingsBlue.withValues(alpha: .18)
            : AppColors.primaryPaleColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: attivo
              ? kSettingsBlue.withValues(alpha: .55)
              : AppColors.lineColor,
        ),
      ),
      child: const Icon(Icons.settings_outlined, size: 19, color: kSettingsBlue),
    );
  }
}

/// Apre il pannello impostazioni come tenda che scende dal bottone.
Future<void> showSettingsPanel(BuildContext context, {Rect? anchor}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
      barrierDismissible: true,
      barrierLabel: 'Impostazioni',
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, animation, __) =>
          _SettingsOverlay(animation: animation, anchor: anchor),
    ),
  );
}

class _SettingsOverlay extends StatelessWidget {
  final Animation<double> animation;
  final Rect? anchor;

  const _SettingsOverlay({required this.animation, this.anchor});

  @override
  Widget build(BuildContext context) {
    final schermo = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);

    final top = (anchor?.bottom ?? (padding.top + 56)) + 10;
    final destra = anchor == null ? 20.0 : (schermo.width - anchor!.right);
    final larghezza =
        (schermo.width - destra - 16).clamp(260.0, 340.0).toDouble();
    final altezzaMax = schermo.height - top - padding.bottom - 24;

    final tendina = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return AnimatedBuilder(
      animation: tendina,
      builder: (context, _) {
        final t = tendina.value;
        return Stack(
          children: [
            // Sfondo molto sfocato e velato di bianco neutro (mai azzurro),
            // ma non coprente: la pagina sotto si intravede appena, cosi' si
            // capisce di essere "sopra" a qualcosa e non su un'altra
            // schermata.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).maybePop(),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30 * t, sigmaY: 30 * t),
                  child: Container(
                    color: (AppTheme.isDark
                            ? const Color(0xFF0E1216)
                            : Colors.white)
                        .withValues(alpha: (AppTheme.isDark ? .58 : .55) * t),
                  ),
                ),
              ),
            ),

            // L'ingranaggio resta al suo posto, nitido, anche a pannello
            // aperto: e' l'aggancio visivo della tenda.
            if (anchor != null)
              Positioned(
                left: anchor!.left,
                top: anchor!.top,
                width: anchor!.width,
                height: anchor!.height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const SettingsGearIcon(attivo: true),
                ),
              ),

            Positioned(
              top: top,
              right: destra,
              width: larghezza,
              child: Opacity(
                opacity: t,
                child: Align(
                  alignment: Alignment.topRight,
                  // heightFactor: la tenda si srotola dall'alto verso il
                  // basso invece di comparire di colpo.
                  heightFactor: t,
                  child: Transform.scale(
                    scale: .97 + .03 * t,
                    alignment: Alignment.topRight,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: altezzaMax),
                      child: GestureDetector(
                        onTap: () {},
                        child: const _SettingsPanel(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SettingsPanel extends StatefulWidget {
  const _SettingsPanel();

  @override
  State<_SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<_SettingsPanel> {
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _biometriaSupportata = false;
  bool _biometriaAttiva = false;
  bool _isFaceId = true;

  @override
  void initState() {
    super.initState();
    _caricaStato();
  }

  Future<void> _caricaStato() async {
    bool supportata = false;
    bool volto = true;
    try {
      supportata = await _localAuth.canCheckBiometrics &&
          await _localAuth.isDeviceSupported();
      if (supportata) {
        final disponibili = await _localAuth.getAvailableBiometrics();
        supportata = disponibili.isNotEmpty;
        volto = disponibili.contains(BiometricType.face);
      }
    } catch (_) {
      supportata = false;
    }

    // "Attivo" solo se l'utente l'ha davvero acceso E le credenziali
    // biometriche esistono: niente interruttore acceso da solo.
    final salvate = await SecureCredentialsStore.readBiometricCredentials();
    final attiva =
        await SecureCredentialsStore.isBiometricEnabled() && salvate != null;
    if (!attiva) {
      await SecureCredentialsStore.setBiometricEnabled(false);
    }

    if (!mounted) return;
    setState(() {
      _biometriaSupportata = supportata;
      _isFaceId = volto;
      _biometriaAttiva = attiva;
    });
  }

  String get _nomeBiometria => _isFaceId ? 'Face ID' : 'Touch ID';

  /// Spiega COSA sta per succedere prima di qualunque richiesta di sistema.
  /// Il permesso del sistema operativo si puo' concedere una volta sola:
  /// l'utente deve arrivarci sapendo quali dati sono coinvolti.
  Future<bool> _chiediConsenso({
    required IconData icona,
    required String titolo,
    required String testo,
  }) async {
    final loc = AppLocalizations.of(context);
    final risposta = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .38),
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.canvasColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        icon: StudentIconBadge(
          icon: icona,
          base: kSettingsBlue,
          dark: kSettingsBlue,
          size: 52,
          iconSize: 24,
        ),
        title: Text(
          titolo,
          textAlign: TextAlign.center,
          style: displayStyle(size: 17, weight: FontWeight.w800),
        ),
        content: Text(
          testo,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: AppColors.inkSoft,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              loc.translate('annulla_button'),
              style: TextStyle(color: AppColors.inkSoft),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kSettingsBlue),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(loc.translate('privacy_continue')),
          ),
        ],
      ),
    );
    return risposta ?? false;
  }

  /// Accensione delle notifiche: prima la spiegazione, poi il permesso di
  /// sistema. Se il permesso non arriva, l'interruttore resta giu': tenerlo
  /// acceso racconterebbe una bugia all'utente.
  Future<void> _cambiaNotifiche(bool attiva) async {
    final loc = AppLocalizations.of(context);
    final settings = context.read<SettingsProvider>();

    if (!attiva) {
      await settings.setNotifications(false);
      return;
    }

    final consenso = await _chiediConsenso(
      icona: Icons.notifications_active_outlined,
      titolo: loc.translate('privacy_notifications_title'),
      testo: loc.translate('privacy_notifications_body'),
    );
    if (!consenso || !mounted) return;

    // Il plugin chiede il permesso solo su iOS: altrove non c'e' nulla da
    // negare, quindi si considera concesso.
    bool concesso = Theme.of(context).platform != TargetPlatform.iOS;
    try {
      final esito = await getIt<NotificationService>().requestPermissions();
      concesso = concesso || esito;
    } catch (_) {
      // Plugin non disponibile su questa piattaforma: non si blocca nulla.
    }
    if (!mounted) return;

    if (!concesso) {
      _avviso(loc.translate('notifications_denied'), warning: true);
      return;
    }
    await settings.setNotifications(true);
  }

  /// UNICO punto dell'app in cui si chiede la biometria per attivarla:
  /// mai al login, mai all'avvio. La richiesta di sistema compare solo
  /// perche' l'utente ha alzato questo interruttore.
  Future<void> _cambiaBiometria(bool attiva) async {
    final loc = AppLocalizations.of(context);

    if (!attiva) {
      await SecureCredentialsStore.clearBiometricCredentials();
      if (!mounted) return;
      setState(() => _biometriaAttiva = false);
      _avviso(loc.translate('settings_biometric_disabled'), warning: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    final password = auth.password;
    final salvate = await SecureCredentialsStore.read();
    final username = salvate?.username ?? auth.authenticatedUser?.user.userId;

    if (username == null || username.isEmpty || password == null) {
      if (!mounted) return;
      _avviso(loc.translate('settings_biometric_need_login'), warning: true);
      return;
    }

    // Consenso informato prima del prompt di sistema: si dice all'utente
    // dove finiscono le credenziali e che restano sul dispositivo.
    final consenso = await _chiediConsenso(
      icona: _isFaceId ? Icons.face_retouching_natural : Icons.fingerprint,
      titolo: loc.translate('privacy_biometric_title'),
      testo: loc.translate('privacy_biometric_body'),
    );
    if (!consenso || !mounted) return;

    bool confermato = false;
    try {
      confermato = await _localAuth.authenticate(
        localizedReason:
            '${loc.translate('settings_biometric_confirm')} $_nomeBiometria',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
        sensitiveTransaction: true,
      );
    } catch (_) {
      confermato = false;
    }
    if (!confermato) return;

    await SecureCredentialsStore.saveBiometricCredentials(
      username: username,
      password: password,
    );
    await SecureCredentialsStore.setBiometricEnabled(true);
    if (!mounted) return;
    setState(() => _biometriaAttiva = true);
    _avviso('$_nomeBiometria ${loc.translate('settings_enabled_suffix')}');
  }

  void _avviso(String messaggio, {bool warning = false}) {
    final navigator = Navigator.of(context);
    showStudentToast(navigator.context, messaggio, warning: warning);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final settings = context.watch<SettingsProvider>();

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDarkColor
                  .withValues(alpha: AppTheme.isDark ? .45 : .16),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          // Vetro come la navbar: lascia trasparire un soffio di pagina.
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.canvasColor
                    .withValues(alpha: AppTheme.isDark ? .84 : .90),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: kSettingsBlue
                      .withValues(alpha: AppTheme.isDark ? .24 : .18),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            loc.translate('settings_title'),
                            style:
                                displayStyle(size: 17, weight: FontWeight.w800),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).maybePop(),
                          child: Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primaryPaleColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.close_rounded,
                                size: 16, color: AppColors.inkSoft),
                          ),
                        ),
                      ],
                    ),

                    // 1 �� Aspetto
                    _SectionLabel(loc.translate('settings_appearance')),
                    _SegmentedChoice(
                      options: [
                        loc.translate('settings_theme_system'),
                        loc.translate('settings_theme_light'),
                        loc.translate('settings_theme_dark'),
                      ],
                      selected: settings.themeMode == ThemeMode.light
                          ? 1
                          : settings.themeMode == ThemeMode.dark
                              ? 2
                              : 0,
                      onSelected: (i) {
                        final modo = i == 1
                            ? ThemeMode.light
                            : i == 2
                                ? ThemeMode.dark
                                : ThemeMode.system;
                        context.read<SettingsProvider>().setThemeMode(modo);
                      },
                    ),

                    // 2 · Lingua
                    _SectionLabel(loc.translate('settings_language')),
                    _SegmentedChoice(
                      options: [
                        loc.translate('settings_language_system'),
                        'Italiano',
                        'English',
                      ],
                      selected: settings.languageCode == 'it'
                          ? 1
                          : settings.languageCode == 'en'
                              ? 2
                              : 0,
                      onSelected: (i) {
                        final locale = i == 1
                            ? const Locale('it')
                            : i == 2
                                ? const Locale('en')
                                : null;
                        context.read<SettingsProvider>().setLocale(locale);
                      },
                    ),

                    // 3 · Notifiche
                    _SectionLabel(loc.translate('settings_notifications')),
                    _SettingSwitch(
                      title: loc.translate('settings_notifications_enable'),
                      value: settings.notifications,
                      onChanged: _cambiaNotifiche,
                    ),
                    _SettingSwitch(
                      title: loc.translate('settings_notifications_grades'),
                      value: settings.gradeNotifications,
                      enabled: settings.notifications,
                      onChanged: (v) => context
                          .read<SettingsProvider>()
                          .setGradeNotifications(v),
                    ),

                    // 4 · Accesso
                    _SectionLabel(loc.translate('settings_security')),
                    _SettingSwitch(
                      title:
                          '${loc.translate('settings_biometric_login')} $_nomeBiometria',
                      subtitle: _biometriaSupportata
                          ? loc.translate('settings_biometric_hint')
                          : loc.translate('settings_biometric_unavailable'),
                      value: _biometriaAttiva,
                      enabled: _biometriaSupportata,
                      onChanged: _cambiaBiometria,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 9.5,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
            color: AppColors.inkFaint,
          ),
        ),
      );
}

/// Selettore a tre segmenti (tema, lingua): solo testo, niente icone, cosi'
/// la riga resta pulita.
class _SegmentedChoice extends StatelessWidget {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelected;

  const _SegmentedChoice({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.primaryPaleColor,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected
                        ? AppColors.canvasColor
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: i == selected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .07),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    options[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: i == selected
                          ? AppColors.inkColor
                          : AppColors.inkSoft,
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

class _SettingSwitch extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _SettingSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkColor,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Switch.adaptive(
              value: value,
              onChanged: enabled ? onChanged : null,
              activeTrackColor: kSettingsBlue,
            ),
          ],
        ),
      ),
    );
  }
}
