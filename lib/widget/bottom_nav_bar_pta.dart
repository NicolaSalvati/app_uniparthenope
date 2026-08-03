import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'package:appuniparthenope/widget/native_tab_bar.dart';

class BottomNavBarPTAComponent extends StatelessWidget {
  const BottomNavBarPTAComponent({super.key});

  @override
  Widget build(BuildContext context) {
    final navigationProvider = Provider.of<BottomNavBarProvider>(context);
    final examDataProvider =
        Provider.of<ExamDataProvider>(context, listen: false);
    final loc = AppLocalizations.of(context);

    return NativeTabBar(
      items: [
        NavTabSpec(
          iconName: 'house.fill',
          icon: Icons.home_rounded,
          label: loc.translate('nav_home'),
        ),
        NavTabSpec(
          iconName: 'rectangle.portrait.and.arrow.right',
          icon: Icons.logout_rounded,
          label: loc.translate('logout'),
        ),
      ],
      // Il logout non e' una destinazione: non resta mai "accesa".
      currentIndex: navigationProvider.currentIndex == 0 ? 0 : null,
      onTap: (index) {
        navigationProvider.updateIndex(index);
        _handleNavigation(context, index, examDataProvider);
      },
      tint: kNavBarBlue,
    );
  }

  void _handleNavigation(
      BuildContext context, int index, ExamDataProvider examDataProvider) {
    switch (index) {
      case 0:
        _replaceIfNeeded(context, '/homePTA');
        break;
      case 1:
        examDataProvider.clearReservations();
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return const LogoutConfirmationDialog();
          },
        );
        break;
    }
  }

  void _replaceIfNeeded(BuildContext context, String routeName) {
    if (ModalRoute.of(context)?.settings.name == routeName) {
      return;
    }

    Navigator.pushReplacementNamed(context, routeName);
  }
}
