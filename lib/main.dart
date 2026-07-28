import 'package:appuniparthenope/app_localizations.dart';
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
import 'package:flutter/material.dart';
import 'package:appuniparthenope/app_routes.dart';
import 'package:provider/provider.dart';

import 'provider/check_exam_provider.dart';
import 'provider/rooms_provider.dart';
import 'provider/professor_schedule_provider.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

// 🧪 Per testare le notifiche, decommenta questa riga e usa TestGradesHelper nel terminale
// import 'package:appuniparthenope/service/test_grades_helper.dart';

void main() async {
  final startupTimer = Stopwatch()..start();

  // Inizializza i binding di Flutter PRIMA di tutto
  WidgetsFlutterBinding.ensureInitialized();
  AppLogger.info('APP START bootstrap begin');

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
        ChangeNotifierProvider(
            create: (context) => ProfessorScheduleProvider()),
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
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AppColors.canvasColor,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primaryColor,
            primary: AppColors.primaryColor,
            surface: Colors.white,
            error: AppColors.errorColor,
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

class AppColors {
  //static const Color primaryColor = Color.fromRGBO(54, 126, 168, 1);
  // Palette identica al prototipo version2 design (frame 390×844).
  static const Color primaryLightColor = Color(0xFF4A80A8);
  static const Color primaryColor = Color(0xFF4A80A8);
  static const Color primaryDarkColor = Color(0xFF1B4D72);
  static const Color primaryMidColor = Color(0xFFC9DCEA);
  static const Color primaryPaleColor = Color(0xFFE4EEF6);
  static const Color accentColor = Color(0xFF1B4D72);
  static const Color detailsColor = Color(0xFF1B4D72);
  static const Color detailsDarkColor = Color(0xFF12354F);
  static const Color errorColor = Color(0xFFC2564B);
  static const Color successColor = Color(0xFF3F7A5C);
  static const Color greenColor = Color(0xFF3F7A5C);
  static const Color greenPale = Color(0xFFDFEAE3);
  static const Color inkColor = Color(0xFF1C2B45);
  static const Color inkSoft = Color(0xFF64738C);
  static const Color inkFaint = Color(0xFF9AA7B8);
  static const Color canvasColor = Color(0xFFFFFFFF);
  static const Color lineColor = Color(0xFFEDF1F5);
  static const Color textColor = inkColor;
  static const Color lightGray = inkSoft;
  static const Color backgroundColor = Colors.white;

  // Token aggiuntivi del mockup "pergamena e oro" (all-screen.html)
  static const Color goldColor = Color(0xFF1B4D72);
  static const Color goldSoftColor = Color(0xFFC9DCEA);
  static const Color goldPaleColor = Color(0xFFE4EEF6);
  static const Color sageColor = Color(0xFF3F7A5C);
  static const Color sageSoftColor = Color(0xFFDFEAE3);
  static const Color coralColor = Color(0xFFC2564B);
  static const Color coralSoftColor = Color(0xFFF5E1DC);
  static const Color parchmentColor = Color(0xFFFFFFFF);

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
