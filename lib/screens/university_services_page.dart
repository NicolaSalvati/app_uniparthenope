import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_localizations.dart';
import '../main.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';

class _Campus {
  final String nome;
  final String indirizzo;
  final String immagine;
  final Color c1;
  final Color c2;

  const _Campus(this.nome, this.indirizzo, this.immagine, this.c1, this.c2);
}

const _campuses = [
  _Campus('Monte S. Angelo', 'Via Generale Parisi, 13 – 80132 Napoli',
      'assets/university/uni_monte.jpg', Color(0xFF1F5878), Color(0xFF5C93B5)),
  _Campus('Centro Direzionale', 'Isola C4 – 80143 Napoli',
      'assets/university/uni_cdn.png', Color(0xFF2E6B9E), Color(0xFF7CA8C4)),
  _Campus('Sede Centrale', 'Via Amm. F. Acton, 38 – 80133 Napoli',
      'assets/university/uni_centrale.png', Color(0xFFB8863F), Color(0xFFE8D6B0)),
  _Campus('Villa Doria d\'Angri', 'Via F. Petrarca, 80 – 80123 Napoli',
      'assets/university/uni_villadoria.jpeg', Color(0xFF3F7A5C), Color(0xFF9DC2AC)),
  _Campus('Via Medina', 'Via Medina, 40 – 80133 Napoli',
      'assets/university/uni_medina.jpeg', Color(0xFF1B4D72), Color(0xFF4A80A8)),
  _Campus('Nola', 'Via G. Pepe – 80035 Nola (NA)',
      'assets/university/uni_nola.jpeg', Color(0xFF64738C), Color(0xFFA6B2C4)),
];

/// Schermata "Sedi e Servizi" del redesign: informazioni sull'Ateneo,
/// mappa dei campus e contatti — raggiungibile dal login (Servizi
/// Universitari) e dal menu principale una volta autenticati.
class UniversityServicesPage extends StatelessWidget {
  const UniversityServicesPage({super.key});

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RColors.parchment,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---- sv-hero ----
            SizedBox(
              height: 230,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(-0.6, -1),
                        end: Alignment(0.6, 1),
                        colors: [Color(0xFF2A5578), Color(0xFF4A80A8), Color(0xFF7CA8C4)],
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _CircleBackButton(
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ---- sv-uni-card ----
            Transform.translate(
              offset: const Offset(0, -30),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: RColors.card,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: RColors.shadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: RColors.gold, width: 1.5),
                          ),
                          child: Image.asset(AppTheme.isDark
                              ? 'assets/logoWhite.png'
                              : 'assets/logo.png'),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context).translate(
                                    'university_full_name_multiline'),
                                style: RText.fraunces(size: 16, height: 1.25),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                  AppLocalizations.of(context).translate(
                                      'public_university_since'),
                                  style: RText.sans(
                                      size: 10.5,
                                      weight: FontWeight.w600,
                                      color: RColors.inkSoft)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 36,
                      height: 2,
                      margin: const EdgeInsets.symmetric(vertical: 14),
                      color: RColors.gold.withValues(alpha: 0.6),
                    ),
                    Text.rich(
                      TextSpan(
                        style: RText.sans(
                            size: 11.5, color: RColors.inkSoft, height: 1.55),
                        children: [
                          TextSpan(
                              text: AppLocalizations.of(context)
                                  .translate('since_word')),
                          TextSpan(
                              text: '1919',
                              style: RText.sans(
                                  size: 11.5,
                                  weight: FontWeight.w700,
                                  color: RColors.ink)),
                          TextSpan(
                              text: AppLocalizations.of(context)
                                  .translate('uni_history_lead_text')),
                          TextSpan(
                              text: AppLocalizations.of(context)
                                  .translate('stat_students_15000'),
                              style: RText.sans(
                                  size: 11.5,
                                  weight: FontWeight.w700,
                                  color: RColors.ink)),
                          TextSpan(
                              text: AppLocalizations.of(context)
                                  .translate('uni_history_trail_text')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _StatCol(
                            n: '1919',
                            l: AppLocalizations.of(context)
                                .translate('stat_foundation_label')),
                        _StatCol(
                            n: '100+',
                            l: AppLocalizations.of(context)
                                .translate('stat_years_history_label')),
                        _StatCol(
                            n: '6',
                            l: AppLocalizations.of(context)
                                .translate('stat_locations_label')),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            _SectionEyebrowTitle(
                eyebrow: AppLocalizations.of(context)
                    .translate('campuses_eyebrow'),
                title: AppLocalizations.of(context).translate('our_uni_label')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _campuses.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (context, i) {
                  final c = _campuses[i];
                  return _CampusCard(campus: c, onMaps: () {
                    _launch(
                        'https://maps.google.com/?q=${Uri.encodeComponent(c.indirizzo)}');
                  });
                },
              ),
            ),

            _SectionEyebrowTitle(
                eyebrow:
                    AppLocalizations.of(context).translate('contacts_eyebrow'),
                title: AppLocalizations.of(context)
                    .translate('contacts_title')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: RColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: RColors.line),
                  boxShadow: RColors.shadow,
                ),
                child: Column(
                  children: [
                    _ContactRow(
                      icon: Icons.call_outlined,
                      text: '+39 081 1234567',
                      onTap: () => _launch('tel:+390811234567'),
                    ),
                    _ContactRow(
                      icon: Icons.location_on_outlined,
                      text: 'Via Amm. F. Acton, 38 – Napoli',
                      onTap: () => _launch(
                          'https://maps.google.com/?q=Via+Amm.+F.+Acton,+38+Napoli'),
                    ),
                    _ContactRow(
                      icon: Icons.public,
                      text: 'www.uniparthenope.it',
                      onTap: () => _launch('https://www.uniparthenope.it'),
                    ),
                    _ContactRow(
                      icon: Icons.receipt_long_outlined,
                      text: 'P.IVA 01877320638',
                      last: true,
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SocialIcon(
                    icon: Icons.facebook,
                    onTap: () => _launch(
                        'https://www.facebook.com/Parthenope/?locale=it_IT'),
                  ),
                  const SizedBox(width: 10),
                  _SocialIcon(
                    icon: Icons.camera_alt_outlined,
                    onTap: () =>
                        _launch('https://www.instagram.com/uniparthenope/'),
                  ),
                  const SizedBox(width: 10),
                  _SocialIcon(
                    icon: Icons.business_center_outlined,
                    onTap: () => _launch(
                        'https://www.linkedin.com/school/universit%C3%A0-degli-studi-di-napoli-\'parthenope\'/'),
                  ),
                  const SizedBox(width: 10),
                  _SocialIcon(
                    icon: Icons.ondemand_video_outlined,
                    onTap: () => _launch(
                        'https://www.youtube.com/channel/UCNBZALzU97MuIKSMS_gnO6A'),
                  ),
                ],
              ),
            ),

            // ---- sv-footer ----
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(gradient: RColors.heroGradient),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6), width: 1.5),
                    ),
                    child: Image.asset('assets/logoWhite.png'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                      AppLocalizations.of(context)
                          .translate('university_full_name'),
                      textAlign: TextAlign.center,
                      style: RText.sans(
                          size: 11.5, weight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('app@Uniparthenope',
                      style: RText.sans(
                          size: 10, color: Colors.white.withValues(alpha: 0.55))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleBackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CircleBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.9),
          boxShadow: RColors.shadow,
        ),
        child: Icon(Icons.arrow_back_ios_new_rounded,
            size: 15, color: RColors.azzurroDeep),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String n;
  final String l;
  const _StatCol({required this.n, required this.l});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(n,
              style: RText.fraunces(
                  size: 19, weight: FontWeight.w700, color: RColors.azzurroDeep)),
          const SizedBox(height: 2),
          Text(l,
              style: RText.sans(
                  size: 9,
                  weight: FontWeight.w700,
                  color: RColors.inkSoft,
                  letterSpacing: 0.5)),
        ],
      ),
    );
  }
}

class _SectionEyebrowTitle extends StatelessWidget {
  final String eyebrow;
  final String title;
  const _SectionEyebrowTitle({required this.eyebrow, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 30, bottom: 18),
      child: Column(
        children: [
          Text(eyebrow.toUpperCase(),
              style: RText.sans(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: RColors.gold,
                  letterSpacing: 1.4)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 26, height: 2, color: RColors.goldSoft),
              const SizedBox(width: 14),
              Text(title, style: RText.fraunces(size: 18)),
              const SizedBox(width: 14),
              Container(width: 26, height: 2, color: RColors.goldSoft),
            ],
          ),
        ],
      ),
    );
  }
}

class _CampusCard extends StatelessWidget {
  final _Campus campus;
  final VoidCallback onMaps;
  const _CampusCard({required this.campus, required this.onMaps});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [campus.c1, campus.c2],
              ),
              image: DecorationImage(
                image: AssetImage(campus.immagine),
                fit: BoxFit.cover,
                onError: (_, __) {},
              ),
              boxShadow: RColors.shadow,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(campus.nome,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: RText.fraunces(size: 13, weight: FontWeight.w600)),
        Text(campus.indirizzo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: RText.sans(size: 10, color: RColors.inkSoft, height: 1.3)),
        GestureDetector(
          onTap: onMaps,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.place_outlined, size: 12, color: RColors.azzurroDeep),
                const SizedBox(width: 3),
                Text(AppLocalizations.of(context).translate('maps_label'),
                    style: RText.sans(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: RColors.azzurroDeep)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  final bool last;
  const _ContactRow(
      {required this.icon, required this.text, this.onTap, this.last = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: RColors.line)),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: RColors.azzurroPale,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 15, color: RColors.azzurro),
            ),
            const SizedBox(width: 12),
            Text(text,
                style: RText.sans(
                    size: 12, weight: FontWeight.w600, color: RColors.ink)),
          ],
        ),
      ),
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _SocialIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: RColors.line, width: 1.5),
        ),
        child: Icon(icon, size: 16, color: RColors.azzurroDeep),
      ),
    );
  }
}
