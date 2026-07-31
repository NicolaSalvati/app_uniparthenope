import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/widget/navbar.dart';
import 'package:flutter/material.dart';

class HomeRestaurateursPage extends StatelessWidget {
  const HomeRestaurateursPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NavbarComponent(),
      body: Container(
        color: AppColors.canvasColor,
        child: Center(
          child: Text(
            'Benvenuti Ristoratori',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.inkColor,
            ),
          ),
        ),
      ),
    );
  }
}
