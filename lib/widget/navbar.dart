import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/widget/student_shell.dart';

import '../screens/loginpage.dart';
import '../screens/pta/home_pta.dart';

class NavbarComponent extends StatelessWidget implements PreferredSizeWidget {
  const NavbarComponent({
    super.key,
    this.role,
    this.showBackButton = true,
    this.onBack,
  });

  final String? role;
  final bool showBackButton;

  /// Azione personalizzata della freccia indietro (usata dai sottomenu).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final title =
        AppLocalizations.of(context).translate('university_full_name');
    return AppBar(
      backgroundColor: AppColors.primaryColor,
      centerTitle: true,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(70),
          bottomRight: Radius.circular(70),
        ),
      ),
      title: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('assets/logoWhite.png', width: 30, height: 30),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.white),
          ),
        ],
      ),
      leading: showBackButton
          ? IconButton(
              color: Colors.white,
              icon: const Icon(Icons.arrow_back),
              onPressed: onBack ??
                  () {
                // Controlla il valore di role e naviga di conseguenza
                if (role == 'PTA') {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PTAHomePage(),
                    ),
                  );
                } else if (role == 'Guest') {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginForm(),
                    ),
                  );
                } else {
                  // Default: torna alla home. Questa pagina e' aperta SOPRA
                  // la StudentShell gia' viva (le 5 tab con la tab bar
                  // nativa "liquid glass"): un `pushReplacement` verso una
                  // `HomePage()` nuova ne costruiva una seconda, fuori dalla
                  // shell, con una sua tab bar nativa indipendente che
                  // condivideva lo stesso canale della prima — da li' i tap
                  // che aprivano la schermata sbagliata o restavano bloccati.
                  // `apriTabStudente` invece chiude questa pagina e
                  // riattiva la tab Home della shell esistente.
                  if (!apriTabStudente(context, '/homePage')) {
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/homePage', (r) => false);
                  }
                }
              },
            )
          : null, // Se showBackButton è false, non mostrare l'IconButton
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(80);
}
