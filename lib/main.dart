import 'package:appuniparthenope/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/service_locator.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/provider/professor_provider.dart';
import 'package:appuniparthenope/provider/taxes_provider.dart';
import 'package:appuniparthenope/provider/weather_provider.dart';
import 'package:appuniparthenope/provider/update_provider.dart';
import 'package:appuniparthenope/screens/loginpage.dart';
import 'package:appuniparthenope/service/notification_service.dart';
import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:appuniparthenope/app_routes.dart';
import 'package:provider/provider.dart';

import 'provider/check_exam_provider.dart';
import 'provider/rooms_provider.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

// 🧪 Per testare le notifiche, decommenta questa riga e usa TestGradesHelper nel terminale
// import 'package:appuniparthenope/service/test_grades_helper.dart';

void main() async {
  final startupTimer = Stopwatch()..start();

  // Inizializza i binding di Flutter PRIMA di tutto
  WidgetsFlutterBinding.ensureInitialized();
  AppLogger.info('APP START bootstrap begin');

  // Barra di navigazione di sistema Android nascosta: l'app usa la propria
  // navbar. Se l'utente la richiama con un gesto dal bordo, la barra di
  // sistema torna a nascondersi da sola dopo circa 5 secondi.
  // (Portato dal branch di redesign di un contributore, repo locale
  // app_uniparthenope non su git, lib/main.dart.)
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: [SystemUiOverlay.top],
  );
  SystemChrome.setSystemUIChangeCallback((overlaysVisible) async {
    if (!overlaysVisible) return;
    await Future.delayed(const Duration(seconds: 5));
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top],
    );
  });

  // Inizializza Dependency Injection
  setupServiceLocator();
  AppLogger.info(
      'APP START service locator initialized at ${startupTimer.elapsedMilliseconds}ms');

  // Log del primo frame per misurare il tempo di startup percepito.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    AppLogger.info(
        'APP START first frame rendered at ${startupTimer.elapsedMilliseconds}ms');
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        ChangeNotifierProvider(create: (context) => ExamDataProvider()),
        ChangeNotifierProvider(create: (context) => CheckDateExamProvider()),
        ChangeNotifierProvider(create: (context) => ProfessorDataProvider()),
        ChangeNotifierProvider(create: (context) => WeatherDataProvider()),
        ChangeNotifierProvider(create: (context) => TaxesDataProvider()),
        ChangeNotifierProvider(create: (context) => RoomsProvider()),
        ChangeNotifierProvider(create: (context) => BottomNavBarProvider()),
        ChangeNotifierProvider(create: (context) => UpdateProvider()),
      ],
      child: const MyApp(),
    ),
  );
  AppLogger.info(
      'APP START runApp completed at ${startupTimer.elapsedMilliseconds}ms');

  // Inizializzazione notifiche spostata fuori dal critical path del first frame.
  scheduleMicrotask(() async {
    try {
      final notificationService = getIt<NotificationService>();
      await notificationService.initialize();
      AppLogger.info(
          'APP START notifications initialized at ${startupTimer.elapsedMilliseconds}ms');
    } catch (e, stackTrace) {
      AppLogger.error('APP START notifications init failed', e, stackTrace);
    }
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        supportedLocales: const [
          Locale('en'), // Inglese
          Locale('it'), // Italiano
        ],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const LoginForm(),
        // La dimensione dei caratteri di sistema non altera il layout: le
        // schermate del redesign hanno misure fisse pensate per il mockup
        // approvato. Portato dal branch di redesign di un contributore
        // (repo locale app_uniparthenope non su git, lib/main.dart) — è un
        // compromesso di accessibilità consapevole: chi ha impostato un
        // testo di sistema più grande non lo vedrà riflesso in app.
        builder: (context, child) => MediaQuery(
          data:
              MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        ),
        // Scorrimento con rimbalzo morbido, identico su iOS e Android.
        scrollBehavior: const _UniformScrollBehavior(),
        theme: ThemeData(
          // Public Sans di default per qualsiasi testo che non passi
          // esplicitamente per RText (bottoni, campi, dialoghi di sistema):
          // altrimenti ricade sul font di sistema, diverso dal mockup.
          textTheme: GoogleFonts.publicSansTextTheme(),
          // Transizioni tra pagine in stile iOS su entrambe le piattaforme.
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: CupertinoPageTransitionsBuilder(),
              TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            },
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryColor,
            ),
          ),
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: AppColors.primaryColor, // Cambia il colore del cursore
            selectionColor: AppColors.primaryColor
                .withValues(alpha: 0.5), // Cambia colore selezione
            selectionHandleColor: AppColors
                .primaryColor, // Cambia colore delle maniglie di selezione
          ),
        ),
        routes: AppRoutes.routes,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        initialRoute: '/',
        debugShowCheckedModeBanner: false);
  }
}

/// Scorrimento uniforme su tutte le piattaforme: fisica con rimbalzo morbido
/// in stile iOS e nessun bagliore di overscroll su Android.
/// Portato dal branch di redesign di un contributore (repo locale
/// app_uniparthenope non su git, lib/main.dart).
class _UniformScrollBehavior extends ScrollBehavior {
  const _UniformScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}

class AppColors {
  //static const Color primaryColor = Color.fromRGBO(54, 126, 168, 1);
  static const Color primaryLightColor = Color.fromARGB(255, 98, 160, 193);
  static const Color primaryColor = Color.fromRGBO(69, 139, 177, 1);
  static const Color primaryDarkColor = Color.fromARGB(255, 20, 94, 129);
  static const Color accentColor = Color.fromARGB(255, 206, 134, 11);
  static const Color detailsColor = Color.fromRGBO(231, 171, 27, 1);
  static const Color detailsDarkColor = Color.fromARGB(255, 153, 117, 35);
  static const Color errorColor = Color.fromRGBO(178, 31, 31, 1);
  static const Color successColor = Color.fromRGBO(48, 186, 23, 1);
  static const Color textColor = Colors.black;
  static const Color lightGray = Colors.grey;
  static const Color backgroundColor = Colors.white;

  static const LinearGradient blueGradient = LinearGradient(
    colors: [
      primaryLightColor,
      primaryColor,
      primaryDarkColor,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient yellowGradient = LinearGradient(
    colors: [
      detailsColor,
      detailsDarkColor,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  Widget gradientBlueText(String text, TextStyle style) {
    return ShaderMask(
      shaderCallback: (bounds) => blueGradient.createShader(bounds),
      child: Text(
        text,
        style: style.copyWith(color: Colors.white),
      ),
    );
  }

  Widget gradientYellowText(String text, TextStyle style,
      {FontWeight? weight}) {
    return ShaderMask(
      shaderCallback: (bounds) => yellowGradient.createShader(bounds),
      child: Text(
        text,
        style: style.copyWith(
          color: Colors.white,
          fontWeight: weight ?? style.fontWeight,
        ),
      ),
    );
  }

  Widget gradientText(String text, TextStyle style, bool isBold) {
    if (isBold) {
      return gradientYellowText(text, style, weight: FontWeight.w500);
    }

    return gradientBlueText(text, style);
  }
}

String toCamelCase(String? text) {
  return text!.toLowerCase().split(' ').map((word) {
    if (word.isNotEmpty) {
      return word[0].toUpperCase() + word.substring(1);
    }
    return '';
  }).join(' ');
}
