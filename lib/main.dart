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

/// Sorgente unica del tema chiaro/scuro corrente. `AppColors` (statico,
/// senza BuildContext) legge `isDark` per decidere quale tonalita'
/// restituire; viene tenuto aggiornato da [_MyAppState.didChangePlatformBrightness]
/// PRIMA del `setState` che ricostruisce l'albero, cosi' i getter vedono
/// sempre il valore fresco quando i widget vengono ridisegnati.
class AppTheme {
  static Brightness _brightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;

  static bool get isDark => _brightness == Brightness.dark;

  static void update(Brightness brightness) => _brightness = brightness;
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    AppTheme.update(WidgetsBinding.instance.platformDispatcher.platformBrightness);
    setState(() {});
  }

  /// `theme:`/`darkTheme:` di MaterialApp devono restare DUE oggetti fissi
  /// e distinti (Flutter sceglie tra loro in base al sistema): non possono
  /// dipendere dai getter dinamici di [AppColors] (che riflettono un solo
  /// stato "corrente" alla volta, non "il chiaro" e "il scuro"
  /// contemporaneamente). Per questo qui si usano colori letterali fissi
  /// per seed/sfondo — servono solo ai pochi widget Material nativi
  /// (TextField, cursore, selezione testo): la UI custom dell'app legge
  /// sempre `AppColors.*` direttamente, che e' gia' dinamico da solo.
  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    const seed = Color(0xFF4A80A8);
    const error = Color(0xFFC2564B);
    final background = dark ? const Color(0xFF10181F) : Colors.white;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: brightness,
        error: error,
        surface: background,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: seed),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: seed,
        selectionColor: seed.withValues(alpha: 0.5),
        selectionHandleColor: seed,
      ),
    );
  }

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
        themeMode: ThemeMode.system,
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        routes: AppRoutes.routes,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        initialRoute: '/',
        debugShowCheckedModeBanner: false);
  }
}

/// Ogni colore e' un getter (non piu' `static const`) che restituisce la
/// tonalita' chiara o scura in base al tema di sistema corrente
/// ([AppTheme.isDark]). La sintassi di chiamata (`AppColors.inkColor`)
/// resta identica ovunque venga gia' usata: non serve toccare i punti che
/// la referenziano, solo rimuovere `const` dove obbligava una costante di
/// compilazione (vedi le espressioni `const ... AppColors....` sparse
/// nell'app, sistemate separatamente).
///
/// Ruoli e regola di conversione:
/// - superfici/sfondi chiari (canvas, pale, mid, line, pale-verdi/corallo):
///   diventano blu/verde/corallo scuri desaturati, non nero puro;
/// - testo (ink*): si inverte verso toni chiari;
/// - accento/brand (primary*, error, green/success): stesso hue, solo
///   leggermente schiarito per il contrasto AA — NON si inverte, resta una
///   superficie "scura" che funziona anche su pagina scura (es. l'header
///   con gradiente blu resta blu in entrambi i temi).
class AppColors {
  //static const Color primaryColor = Color.fromRGBO(54, 126, 168, 1);
  // Palette identica al prototipo version2 design (frame 390×844).
  static Color get primaryLightColor =>
      AppTheme.isDark ? const Color(0xFF5C97C2) : const Color(0xFF4A80A8);
  static Color get primaryColor =>
      AppTheme.isDark ? const Color(0xFF5C97C2) : const Color(0xFF4A80A8);
  static Color get primaryDarkColor =>
      AppTheme.isDark ? const Color(0xFF2A6690) : const Color(0xFF1B4D72);
  static Color get primaryMidColor =>
      AppTheme.isDark ? const Color(0xFF2C4A63) : const Color(0xFFC9DCEA);
  static Color get primaryPaleColor =>
      AppTheme.isDark ? const Color(0xFF16283A) : const Color(0xFFE4EEF6);
  static Color get accentColor => primaryDarkColor;
  static Color get detailsColor => primaryDarkColor;
  static Color get detailsDarkColor =>
      AppTheme.isDark ? const Color(0xFF1B4D72) : const Color(0xFF12354F);
  static Color get errorColor =>
      AppTheme.isDark ? const Color(0xFFE0776B) : const Color(0xFFC2564B);
  static Color get successColor =>
      AppTheme.isDark ? const Color(0xFF5FA37D) : const Color(0xFF3F7A5C);
  static Color get greenColor =>
      AppTheme.isDark ? const Color(0xFF5FA37D) : const Color(0xFF3F7A5C);
  static Color get greenPale =>
      AppTheme.isDark ? const Color(0xFF16332A) : const Color(0xFFDFEAE3);
  static Color get inkColor =>
      AppTheme.isDark ? const Color(0xFFEAF0F6) : const Color(0xFF1C2B45);
  static Color get inkSoft =>
      AppTheme.isDark ? const Color(0xFF9FB0C4) : const Color(0xFF64738C);
  static Color get inkFaint =>
      AppTheme.isDark ? const Color(0xFF6B7C90) : const Color(0xFF9AA7B8);
  static Color get canvasColor =>
      AppTheme.isDark ? const Color(0xFF10181F) : const Color(0xFFFFFFFF);
  static Color get lineColor =>
      AppTheme.isDark ? const Color(0xFF223243) : const Color(0xFFEDF1F5);
  static Color get textColor => inkColor;
  static Color get lightGray => inkSoft;
  static Color get backgroundColor => canvasColor;

  // Token aggiuntivi del mockup "pergamena e oro" (all-screen.html)
  static Color get goldColor => primaryDarkColor;
  static Color get goldSoftColor => primaryMidColor;
  static Color get goldPaleColor => primaryPaleColor;
  static Color get sageColor => greenColor;
  static Color get sageSoftColor => greenPale;
  static Color get coralColor => errorColor;
  static Color get coralSoftColor =>
      AppTheme.isDark ? const Color(0xFF3A241F) : const Color(0xFFF5E1DC);
  static Color get parchmentColor => canvasColor;

  static LinearGradient get blueGradient => LinearGradient(
        colors: [
          primaryLightColor,
          primaryColor,
          primaryDarkColor,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get yellowGradient => LinearGradient(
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
