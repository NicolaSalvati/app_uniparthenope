import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/widget/navbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../provider/auth_provider.dart';
import '../../utilityFunctions/student_utils_function.dart';
import '../../widget/HomeWidget/section_title.dart';
import '../../widget/HomeWidget/service_user_group.dart';
import '../../widget/ServicesWidget/PTAWidget/pta_card.dart';
import '../../widget/bottom_nav_bar_pta.dart';

class PTAHomePage extends StatefulWidget {
  const PTAHomePage({super.key});

  @override
  State<PTAHomePage> createState() => _PTAHomePageState();
}

class _PTAHomePageState extends State<PTAHomePage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final authenticatedUser = authProvider.authenticatedUser;

    if (authenticatedUser == null) {
      return Scaffold(
        // Il contenuto passa dietro la barra di vetro: senza questo la
        // rifrazione non avrebbe nulla da piegare.
        extendBody: true,
        appBar: const NavbarComponent(
          role: 'PTA',
          showBackButton: false,
        ),
        body: Center(
          child: Text(
            AppLocalizations.of(context).translate('not_auth'),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.errorColor,
            ),
          ),
        ),
      );
    }

    List<List<Widget>> pages = [
      [
        GestureDetector(
          onTap: () {
            StudentUtils.allRooms(context);
            Navigator.pushNamed(context, '/classroomTeachers');
          },
          child: ServiceCard(
            imagePath: 'assets/icon/services/classroom3.png',
            title: AppLocalizations.of(context).translate('classroom'),
          ),
        ),
        GestureDetector(
          onTap: () {
            Navigator.pushNamed(context, '/libraryPage');
          },
          child: ServiceCard(
            imagePath: 'assets/icon/services/libraryService.png',
            title: AppLocalizations.of(context).translate('library'),
          ),
        ),
      ],
      [
        GestureDetector(
          onTap: () {
            StudentUtils.allEvents(context);
            Navigator.pushNamed(context, '/eventsTeachers');
          },
          child: ServiceCard(
            imagePath: 'assets/icon/services/events2.png',
            title: AppLocalizations.of(context).translate('events'),
          ),
        ),
      ],
      // Aggiungi ulteriori pagine di card qui se necessario
    ];

    return Scaffold(
      appBar: const NavbarComponent(
        role: 'PTA',
        showBackButton: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            // Logo Parthenope
            const SizedBox(height: 20),
            PtaCard(user: authenticatedUser.user, fotoUrl: 'assets/pta.png'),
            const SizedBox(height: 50),
            SectionTitle(
                title: AppLocalizations.of(context).translate('services')),
            const SizedBox(height: 10),
            // PageView con le card e i pallini di navigazione
            SizedBox(
              height: 230,
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemBuilder: (context, index) {
                  return Row(
                    children: pages[index].map((card) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: card,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            // Indicatori circolari per la navigazione delle pagine
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                pages.length,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                  width: 8.0,
                  height: 8.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentPage == index
                        ? AppColors.primaryColor
                        : AppColors.lineColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBarPTAComponent(),
    );
  }
}
