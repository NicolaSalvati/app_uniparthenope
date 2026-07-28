import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_localizations.dart';
import '../provider/auth_provider.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';
import '../widget/redesign/hero_header.dart';
import '../widget/redesign/r_nav_router.dart';
import '../widget/redesign/r_navbar.dart';
import '../widget/qr_code_widget.dart';

class PersonalProfilePage extends StatefulWidget {
  const PersonalProfilePage({super.key});

  @override
  State<PersonalProfilePage> createState() => _PersonalProfilePageState();
}

class _PersonalProfilePageState extends State<PersonalProfilePage> {
  int _tab = 0; // 0 Personali, 1 Accademiche

  @override
  Widget build(BuildContext context) {
    final authenticatedUser =
        Provider.of<AuthProvider>(context).authenticatedUser;
    final userAnagrafe = Provider.of<AuthProvider>(context).anagrafeUser;
    final selectedCareer = Provider.of<AuthProvider>(context).selectedCareer;
    final profileImage = Provider.of<AuthProvider>(context).profileImage;

    if (authenticatedUser == null) {
      return Scaffold(
        backgroundColor: RColors.parchment,
        body: const Center(child: Text('Utente non autenticato')),
        bottomNavigationBar: RNavBar(
          current: null,
          onTap: (tab) => handleRNavTap(context, null, tab),
        ),
      );
    }

    final role = authenticatedUser.user.grpDes;
    final isStudent = role == 'Studenti';
    final localizations = AppLocalizations.of(context);
    final idValue = isStudent
        ? (selectedCareer?['matricola']?.toString() ?? '—')
        : (authenticatedUser.user.docenteId?.toString() ?? 'N/A');
    final fullName =
        '${userAnagrafe?.nome ?? ''} ${userAnagrafe?.cognome ?? ''}'.trim();

    return Scaffold(
      backgroundColor: RColors.parchment,
      extendBody: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RHeroHeader(
              eyebrow: 'Area studente',
              title: 'Il tuo profilo',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: RColors.card,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: RColors.shadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: RColors.gold, width: 3),
                        color: RColors.azzurroPale,
                        image: (profileImage != null &&
                                profileImage.trim().isNotEmpty)
                            ? DecorationImage(
                                image: FileImage(File(profileImage)),
                                fit: BoxFit.cover,
                                onError: (_, __) {},
                              )
                            : const DecorationImage(
                                image: AssetImage(
                                    'assets/user_profile_default.jpg'),
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fullName.isEmpty ? '—' : fullName,
                              style: RText.fraunces(
                                  size: 16, weight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                              isStudent
                                  ? 'MATRICOLA'
                                  : 'ID ${role.toString().toUpperCase()}',
                              style: RText.sans(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: RColors.inkSoft,
                                  letterSpacing: 0.6)),
                          Text(idValue,
                              style: RText.fraunces(
                                  size: 13, weight: FontWeight.w700, color: RColors.gold)),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          child: SizedBox(
                            width: 260,
                            height: 260,
                            child: QRCodeWidget(),
                          ),
                        ),
                      ),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: RColors.azzurroPale,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.qr_code_2_rounded,
                            color: RColors.azzurroDeep, size: 19),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 60),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: RColors.card,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: RColors.shadow,
                    ),
                    child: Row(
                      children: [
                        _SegTab(
                          icon: Icons.person_outline_rounded,
                          label: 'Personali',
                          active: _tab == 0,
                          onTap: () => setState(() => _tab = 0),
                        ),
                        _SegTab(
                          icon: Icons.school_outlined,
                          label: 'Accademiche',
                          active: _tab == 1,
                          onTap: () => setState(() => _tab = 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (userAnagrafe == null)
                    Text('Dati non disponibili.',
                        style: RText.sans(size: 12, color: RColors.inkSoft))
                  else if (_tab == 0) ...[
                    _InfoRow(
                        icon: Icons.fingerprint,
                        label: 'Codice Fiscale',
                        value: userAnagrafe.codFis ?? '—'),
                    _InfoRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Data di Nascita',
                        value:
                            (userAnagrafe.dataNascita ?? '').split(' ').first),
                    _InfoRow(
                        icon: Icons.flag_outlined,
                        label: 'Nazionalità',
                        value: userAnagrafe.desCittadinanza ?? '—'),
                    _InfoRow(
                        icon: Icons.phone_outlined,
                        label: 'Cellulare',
                        value: userAnagrafe.telRes ?? '—'),
                  ] else ...[
                    _InfoRow(
                        icon: Icons.person_outline_rounded,
                        label: localizations.translate('username_label'),
                        value: authenticatedUser.user.userId ?? '—'),
                    _InfoRow(
                        icon: Icons.badge_outlined,
                        label: localizations.translate('role_label'),
                        value: isStudent ? role : (userAnagrafe.ruolo ?? '—')),
                    if (isStudent && selectedCareer != null) ...[
                      _InfoRow(
                          icon: Icons.tag_rounded,
                          label: localizations.translate('course_id_label'),
                          value: selectedCareer['cdsId'].toString()),
                      _InfoRow(
                          icon: Icons.menu_book_outlined,
                          label: localizations.translate('course_label'),
                          value: (selectedCareer['cdsDes'] ?? '').toString()),
                      _InfoRow(
                          icon: Icons.email_outlined,
                          label: localizations
                              .translate('university_email_label'),
                          value: userAnagrafe.emailAte ?? '—',
                          copyable: true),
                    ],
                    if (!isStudent) ...[
                      _InfoRow(
                          icon: Icons.school_outlined,
                          label: localizations.translate('teacher_id_label'),
                          value:
                              authenticatedUser.user.docenteId?.toString() ??
                                  '—'),
                      _InfoRow(
                          icon: Icons.layers_outlined,
                          label: localizations.translate('sector_label'),
                          value: userAnagrafe.settore ?? '—'),
                      _InfoRow(
                          icon: Icons.email_outlined,
                          label: localizations
                              .translate('university_email_label'),
                          value: userAnagrafe.emailAte ?? '—',
                          copyable: true),
                    ],
                  ],
                  SizedBox(height: MediaQuery.paddingOf(context).bottom + 90),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RNavBar(
        current: null,
        onTap: (tab) => handleRNavTap(context, null, tab),
      ),
    );
  }
}

class _SegTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? RColors.azzurroDeep : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 15, color: active ? Colors.white : RColors.inkSoft),
              const SizedBox(width: 6),
              Text(label,
                  style: RText.sans(
                      size: 12,
                      weight: FontWeight.w700,
                      color: active ? Colors.white : RColors.inkSoft)),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool copyable;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.copyable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RColors.line),
        boxShadow: RColors.shadow,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: RColors.azzurroPale,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: RColors.azzurroDeep),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(),
                    style: RText.sans(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: RColors.inkSoft,
                        letterSpacing: 0.4)),
                const SizedBox(height: 2),
                Text(value,
                    style: RText.fraunces(size: 14, weight: FontWeight.w700)),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              icon: const Icon(Icons.copy_rounded,
                  size: 16, color: RColors.inkSoft),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copiato negli appunti')),
                );
              },
            ),
        ],
      ),
    );
  }
}
