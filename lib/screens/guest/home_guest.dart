import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeGuestPage extends StatelessWidget {
  final bool fromStudent;
  const HomeGuestPage({super.key, this.fromStudent = false});

  static const List<_Campus> _campuses = [
    _Campus('Palazzo Pacanowski', 'Via Generale Parisi, 13',
        'assets/university/uni_monte.jpg'),
    _Campus('Centro Direzionale', 'Isola C4', 'assets/university/uni_cdn.jpg'),
    _Campus('Sede Centrale', 'Via Amm. F. Acton, 38',
        'assets/university/uni_centrale.jpg'),
    _Campus('Villa Doria Angri', 'Via F. Petrarca, 80',
        'assets/university/uni_villadoria.jpeg'),
    _Campus('Via Medina', 'Via Medina, 40',
        'assets/university/uni_medina.jpeg'),
    _Campus('Nola', 'Via G. Pepe', 'assets/university/uni_nola.jpeg'),
  ];

  @override
  Widget build(BuildContext context) {
    return StudentFrame(
      // Torna a scorrere tutta insieme (testata e footer inclusi): non più
      // fissi come nel tentativo precedente. Clamping invece del bounce
      // elastico di iOS: lo scroll si ferma esattamente all'inizio della
      // testata e alla fine del footer, senza sforare oltre.
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const ClampingScrollPhysics(),
        children: [
          SizedBox(
            height: 230,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/university/uni_centrale.jpg',
                    fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x662A5578), Color(0xE61B4D72)],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Align(
                      alignment: Alignment.topLeft,
                      // Dal menu studente la freccia riporta al pannello.
                      child: StudentBackButton(
                        onTap: fromStudent
                            ? () => studentBackToMenu(context)
                            : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -30),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: BoxDecoration(
                color: AppColors.canvasColor,
                borderRadius: BorderRadius.circular(22),
                boxShadow: studentShadow,
              ),
              child: Column(
                children: [
                  Image.asset(
                    AppTheme.isDark
                        ? 'assets/logoWhite.png'
                        : 'assets/logo.png',
                    height: 52,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Universita degli Studi\ndi Napoli Parthenope',
                    textAlign: TextAlign.center,
                    style: displayStyle(
                        size: 17, weight: FontWeight.w700, height: 1.3),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ateneo pubblico - dal 1919',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(width: 36, height: 2, color: kGold),
                  const SizedBox(height: 14),
                  Text(
                    'Fondata nel 1919, accoglie oltre 15.000 studenti, 320 docenti e 250 membri dello staff tecnico-amministrativo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Divider(height: 1, color: AppColors.lineColor),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _stat('1919', 'FONDAZIONE')),
                      Container(
                          width: 1, height: 34, color: AppColors.lineColor),
                      Expanded(child: _stat('100+', 'ANNI DI STORIA')),
                      Container(
                          width: 1, height: 34, color: AppColors.lineColor),
                      Expanded(child: _stat('6', 'SEDI')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StudentSectionTitle('Le nostre sedi'),
                const SizedBox(height: 12),
                GridView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _campuses.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: .74,
                  ),
                  itemBuilder: (_, i) => _CampusCard(campus: _campuses[i]),
                ),
                const SizedBox(height: 26),
                const StudentSectionTitle('Contatti'),
                const SizedBox(height: 12),
                StudentListCard(
                  children: [
                    _contact(Icons.phone_rounded, '+39 081 5476111',
                        'tel:+390815476111'),
                    _contact(
                        Icons.location_on_rounded,
                        'Via Amm. F. Acton, 38 - Napoli',
                        'https://maps.google.com/?q=Via+Acton+38+Napoli'),
                    _contact(Icons.language_rounded, 'www.uniparthenope.it',
                        'https://www.uniparthenope.it/'),
                    _contact(
                        Icons.receipt_long_rounded, 'P.IVA 01877320638', null),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 24),
            decoration: BoxDecoration(gradient: studentHeroGradient),
            child: Column(
              children: [
                StudentSeal(size: 44, color: kGoldSoft),
                const SizedBox(height: 12),
                Text(
                  'Universita degli Studi di Napoli Parthenope',
                  textAlign: TextAlign.center,
                  style: displayStyle(
                      size: 13, weight: FontWeight.w600, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  'app@Uniparthenope',
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: .8,
                    fontWeight: FontWeight.w600,
                    color: kGoldSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => Column(
        children: [
          Text(value,
              style: displayStyle(
                  size: 17,
                  weight: FontWeight.w700,
                  color: AppColors.primaryDarkColor)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 8.5,
              letterSpacing: .6,
              fontWeight: FontWeight.w700,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      );

  Widget _contact(IconData icon, String text, String? url) => GestureDetector(
        onTap: url == null
            ? null
            : () =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryPaleColor,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: AppColors.primaryDarkColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkColor,
                  ),
                ),
              ),
              if (url != null)
                Icon(Icons.chevron_right_rounded,
                    size: 20, color: AppColors.inkSoft),
            ],
          ),
        ),
      );
}

class _Campus {
  final String name;
  final String address;
  final String image;
  const _Campus(this.name, this.address, this.image);
}

class _CampusCard extends StatelessWidget {
  final _Campus campus;
  const _CampusCard({required this.campus});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.lineColor),
          boxShadow: studentShadowSm,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 88,
              width: double.infinity,
              child: Image.asset(campus.image, fit: BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    campus.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(size: 12.5, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    campus.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                      onTap: () => launchUrl(
                        Uri.parse('https://maps.google.com/?q='
                            '${Uri.encodeComponent('${campus.name} ${campus.address}')}'),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.place_rounded, size: 13, color: kGold),
                          SizedBox(width: 4),
                          Text(
                            'Maps',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: kGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}

