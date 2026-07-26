import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dart:io';

import '../provider/auth_provider.dart';
import '../service/api_student_service.dart';
import '../service/wallet_service.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';
import '../utilityFunctions/auth_utils_function.dart';
import '../widget/custom_loading_indicator.dart';
import '../widget/qr_code_widget.dart';
import '../widget/redesign/r_nav_router.dart';
import '../widget/redesign/r_navbar.dart';

class PersonalCardPage extends StatefulWidget {
  const PersonalCardPage({super.key});

  @override
  State<PersonalCardPage> createState() => _PersonalCardPageState();
}

class _PersonalCardPageState extends State<PersonalCardPage> {
  bool _qrCodeRequested = false;
  bool _walletBusy = false;
  String? _department;
  bool _departmentResolved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_qrCodeRequested) {
      _qrCodeRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AuthUtilsFunction.qrCodeImg(context);
        }
      });
    }
  }

  String _academicYear() {
    final now = DateTime.now();
    final startYear = now.month >= 9 ? now.year : now.year - 1;
    return '$startYear/${startYear + 1}';
  }

  Future<void> _resolveDepartment(String? corso, dynamic user) async {
    if (_departmentResolved) return;
    _departmentResolved = true;

    final local = ApiStudentService.dipartimentoDaCorso(corso);
    if (local != null) {
      if (mounted) setState(() => _department = local);
      return;
    }

    final remote = await ApiStudentService().studentDepartmentInfo(
      user,
      context,
    );
    if (mounted) setState(() => _department = remote);
  }

  Future<void> _addToWallet() async {
    setState(() => _walletBusy = true);
    final result = await WalletCardService.requestCardLink(context);
    if (!mounted) return;
    setState(() => _walletBusy = false);

    if (result.link != null) {
      await launchUrl(result.link!, mode: LaunchMode.externalApplication);
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.outcome.message),
        backgroundColor:
            result.outcome.success ? RColors.azzurroDeep : RColors.coral,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final authenticatedUser = authProvider.authenticatedUser;
    final user = authenticatedUser?.user;
    final selectedCareer =
        Provider.of<AuthProvider>(context, listen: false).selectedCareer;
    final userAnagrafe = authProvider.anagrafeUser;
    final profileImage = authProvider.profileImage;

    if (authenticatedUser == null || user == null || userAnagrafe == null) {
      return Scaffold(
        backgroundColor: RColors.parchment,
        body: Center(
          child: SizedBox(
            width: 240,
            height: 220,
            child: CustomLoadingIndicator(
              text: AppLocalizations.of(context)
                  .translate('loading_personal_card'),
              slowText: AppLocalizations.of(context)
                  .translate('loading_personal_card_slow'),
              myColor: RColors.azzurroDeep,
            ),
          ),
        ),
      );
    }

    final isStudent = user.grpDes == 'Studenti';
    final cdsDes = selectedCareer?['cdsDes']?.toString();
    if (isStudent) {
      _resolveDepartment(cdsDes, user);
    }

    return Scaffold(
      backgroundColor: RColors.parchment,
      extendBody: true,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _TopWave(
              onBack: () => Navigator.of(context).maybePop(),
              onWallet: isStudent ? _addToWallet : null,
              walletBusy: _walletBusy,
            ),
            Transform.translate(
              offset: const Offset(0, -68),
              child: Column(
                children: [
                  Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: RColors.gold, width: 4),
                      image: (profileImage != null &&
                              profileImage.trim().isNotEmpty)
                          ? DecorationImage(
                              image: FileImage(File(profileImage)),
                              fit: BoxFit.cover,
                              onError: (_, __) {},
                            )
                          : const DecorationImage(
                              image:
                                  AssetImage('assets/user_profile_default.jpg'),
                              fit: BoxFit.cover,
                            ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x591B4D72),
                          blurRadius: 26,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('${userAnagrafe.nome ?? ''} ${userAnagrafe.cognome ?? ''}'
                          .trim(),
                      style: RText.fraunces(size: 24, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('Student Card',
                      style: RText.fraunces(
                          size: 15,
                          weight: FontWeight.w600,
                          color: RColors.gold,
                          style: FontStyle.italic)),
                  Container(
                    width: 40,
                    height: 2,
                    margin: const EdgeInsets.only(top: 12),
                    color: RColors.gold.withValues(alpha: 0.55),
                  ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                    decoration: BoxDecoration(
                      color: RColors.card,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: RColors.shadow,
                    ),
                    child: Column(
                      children: [
                        if (isStudent)
                          _Field(
                            label: 'Matricola',
                            value: selectedCareer?['matricola']?.toString() ??
                                '—',
                          )
                        else
                          _Field(
                            label: 'Matricola',
                            value: user.docenteId?.toString() ?? 'N/A',
                          ),
                        _Field(label: 'Codice Fiscale', value: userAnagrafe.codFis),
                        _Field(
                          label: 'Data di Nascita',
                          value: userAnagrafe.dataNascita?.split(' ').first,
                        ),
                        if (isStudent) ...[
                          _Field(label: 'Corso di Laurea', value: cdsDes),
                          _Field(label: 'Dipartimento', value: _department),
                          _Field(
                              label: 'Anno Accademico',
                              value: _academicYear()),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 132,
                              height: 132,
                              child: FittedBox(
                                fit: BoxFit.contain,
                                child: QRCodeWidget(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              icon: const Icon(Icons.refresh_rounded,
                                  color: RColors.gold, size: 26),
                              onPressed: () =>
                                  AuthUtilsFunction.qrCodeImg(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppLocalizations.of(context)
                              .translate('click_to_big_image'),
                          style: RText.sans(size: 11.5, color: RColors.inkSoft),
                        ),
                        if (isStudent) ...[
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: _walletBusy ? null : _addToWallet,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                color: RColors.azzurroPale,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _walletBusy
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: RColors.azzurroDeep),
                                        )
                                      : const Icon(
                                          Icons.ios_share_rounded,
                                          size: 15,
                                          color: RColors.azzurroDeep),
                                  const SizedBox(width: 7),
                                  Text('Aggiungi al Wallet',
                                      style: RText.sans(
                                          size: 11.5,
                                          weight: FontWeight.w700,
                                          color: RColors.azzurroDeep)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RNavBar(
        current: RNavTab.tessera,
        onTap: (tab) => handleRNavTap(context, RNavTab.tessera, tab),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String? value;
  const _Field({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: RColors.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.only(right: 8),
            decoration: const BoxDecoration(
                color: RColors.azzurro, shape: BoxShape.circle),
          ),
          Text(label,
              style: RText.sans(
                  size: 13, weight: FontWeight.w700, color: RColors.azzurroDeep)),
          const Spacer(),
          Flexible(
            child: Text(
              (value == null || value!.trim().isEmpty) ? '—' : value!,
              textAlign: TextAlign.right,
              style: RText.sans(
                  size: 13, weight: FontWeight.w600, color: RColors.gold),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopWave extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback? onWallet;
  final bool walletBusy;

  const _TopWave(
      {required this.onBack, required this.onWallet, required this.walletBusy});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(gradient: RColors.heroGradient),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipPath(
              clipper: _WaveClipper(),
              child: Container(height: 46, color: RColors.parchment),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: onBack,
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 18),
                      ),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.7),
                          width: 1.5),
                    ),
                    child: Image.asset('assets/logoWhite.png'),
                  ),
                  const SizedBox(height: 8),
                  Text('UNIVERSITY OF NAPLES',
                      style: RText.sans(
                          size: 10,
                          weight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.75),
                          letterSpacing: 1.2)),
                  const SizedBox(height: 2),
                  Text('PARTHENOPE',
                      style: RText.fraunces(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 1.5)),
                ],
              ),
            ),
          ),
          if (onWallet != null)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 4,
              right: 4,
              child: IconButton(
                tooltip: 'Aggiungi al Wallet',
                onPressed: walletBusy ? null : onWallet,
                icon: walletBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.ios_share_rounded,
                        color: Colors.white, size: 20),
              ),
            ),
        ],
      ),
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()..lineTo(0, size.height * 0.5);
    path.cubicTo(
      size.width * 0.25,
      -size.height * 0.6,
      size.width * 0.35,
      size.height * 1.4,
      size.width * 0.55,
      size.height * 0.35,
    );
    path.cubicTo(
      size.width * 0.75,
      -size.height * 0.7,
      size.width * 0.9,
      size.height * 0.5,
      size.width,
      size.height * 0.3,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
