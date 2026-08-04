import 'package:appuniparthenope/screens/info_app_page.dart';
import 'package:appuniparthenope/screens/dottorandi/home_phd.dart';
import 'package:appuniparthenope/screens/personal_card_page.dart';
import 'package:appuniparthenope/screens/student_menu_page.dart';
import 'package:appuniparthenope/screens/pta/library_home.dart';
import 'package:appuniparthenope/screens/pta/home_pta.dart';
import 'package:appuniparthenope/screens/pta/libraryService/registration_form.dart';
import 'package:appuniparthenope/screens/pta/libraryService/view_all_access.dart';
import 'package:appuniparthenope/screens/resturant/home_restaurant.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/screens/student/course_student.dart';
import 'package:appuniparthenope/screens/weather_page.dart';
import 'package:appuniparthenope/screens/student/career_student.dart';
import 'package:appuniparthenope/screens/student/career_selector_page.dart';
import 'package:appuniparthenope/screens/student/reservation_student.dart';
import 'package:appuniparthenope/widget/ServicesWidget/CourseWidget/professor/sessions_available_professor_courses.dart';
import 'package:appuniparthenope/widget/student_shell.dart';
import 'package:appuniparthenope/widget/professor_shell.dart';
import 'package:appuniparthenope/screens/teacher/appelli_professor_test_page.dart';
import 'package:appuniparthenope/screens/teacher/professor_menu_page.dart';
import 'package:flutter/material.dart';
import 'screens/guest/home_guest.dart';
import 'screens/loginpage.dart';
import 'screens/personal_profile.dart';
import 'screens/student/fees_student.dart';
import 'screens/teacher/classroom_teachers.dart';
import 'screens/teacher/course_teachers.dart';
import 'screens/teacher/events_teachers.dart';
import 'screens/teacher/home_professor.dart';
import 'screens/teacher/aule_professor_page.dart';
import 'screens/teacher/corsi_professor_page.dart';
import 'screens/teacher/eventi_professor_page.dart';
import 'screens/teacher/personal_card_professor_page.dart';
import 'screens/teacher/personal_profile_professor_page.dart';

class AppRoutes {
  static const String loginPage = '/loginPage';
  static const String infoAppPage = '/infoAppPage';
  static const String qrCodePage = '/qrCodePage';
  static const String watherPage = '/watherPage';

  //Role
  static const String home = '/homePage';
  static const String homePTA = '/homePTA';
  static const String homeResturant = '/homeResturant';
  static const String homePhD = '/homePhD';
  static const String homeGuest = '/homeGuest';
  static const String campusServices = '/campusServices';

  //Student roots
  static const String profileStudent = '/profileStudent';
  static const String carrerStudent = '/carrerStudent';
  static const String courseStudent = '/courseStudent';
  static const String feesStudent = '/feesStudent';
  static const String reservationStudent = '/reservationStudent';
  static const String listaAppelliStudent = '/listaAppelliStudent';
  static const String careerSelector = '/careerSelector';
  static const String menuStudent = '/menuStudent';

  //Teachers roots
  static const String classroomTeachers = '/classroomTeachers';
  static const String eventsTeachers = '/eventsTeachers';
  static const String courseTeachers = '/courseTeachers';
  static const String sessionsAvailableProfessorCourses = '/sessAvProfCourses';
  static const String homeProfessor = '/homeProfessor';
  static const String esamiProfessor = '/esamiProfessor';
  static const String auleProfessor = '/auleProfessor';
  static const String corsiProfessor = '/corsiProfessor';
  static const String eventiProfessor = '/eventiProfessor';
  static const String qrCodeProfessor = '/qrCodeProfessor';
  static const String profileProfessor = '/profileProfessor';
  static const String menuProfessor = '/menuProfessor';

  //Library roots
  static const String libraryPage = '/libraryPage';
  static const String registrationLibrary = '/registrationLibrary';
  static const String viewAllAccessLibrary = '/viewAllAccessLibrary';

  static final Map<String, WidgetBuilder> routes = {
    loginPage: (context) => const LoginForm(),
    infoAppPage: (context) => const InfoAppPage(),
    qrCodePage: (context) => const PersonalCardPage(),

    //Role
    homePTA: (context) => const PTAHomePage(),
    homeResturant: (context) => const HomeRestaurateursPage(),
    homePhD: (context) => const HomePhDPage(),
    homeGuest: (context) => const HomeGuestPage(),
    campusServices: (context) => const HomeGuestPage(fromStudent: true),

    //Student roots
    profileStudent: (context) => const PersonalProfilePage(),
    carrerStudent: (context) => const StudentCarrerPage(),
    reservationStudent: (context) => const ReservationPage(),
    listaAppelliStudent: (context) => const ListaAppelliPage(),
    courseStudent: (context) => const CourseStudentPage(),
    careerSelector: (context) => const CareerSelectorPage(),
    menuStudent: (context) => const StudentMenuPage(),
    feesStudent: (context) => const FeesUniStudentPage(),
    watherPage: (context) => const WeatherUniPage(),

    //Teachers roots
    classroomTeachers: (context) => const ClassroomTeacherPage(),
    eventsTeachers: (context) => const EventsTeachersPage(),
    courseTeachers: (context) => const CoursesTeachersPage(),
    sessionsAvailableProfessorCourses: (context) =>
        const SessionsAvailableProfessorCourses(),
    homeProfessor: (context) => const HomeProfessorPage(),
    esamiProfessor: (context) => const AppelliProfessorTestPage(),
    auleProfessor: (context) => const AuleProfessorPage(),
    corsiProfessor: (context) => const CorsiProfessorPage(),
    eventiProfessor: (context) => const EventiProfessorPage(),
    qrCodeProfessor: (context) => const PersonalCardProfessorPage(),
    profileProfessor: (context) => const PersonalProfileProfessorPage(),
    menuProfessor: (context) => const ProfessorMenuPage(),

    //Library roots
    libraryPage: (context) => const LibraryPage(),
    registrationLibrary: (context) => const RegistrationForm(),
    viewAllAccessLibrary: (context) => const AccessLogsTable(),
  };

  /// Generatore UNICO di tutte le rotte dell'app: la stessa transizione
  /// morbida vale per ogni schermata (prima ce l'aveva solo la Home, per
  /// questo passando da una tab all'altra le pagine "scattavano").
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    // L'area studente non e' piu' una pagina fra tante: e' la shell
    // persistente che tiene vive le cinque tab e possiede l'unica tab bar.
    // Le voci della barra non generano piu' rotte, quindi qui passa solo
    // la prima apertura (login, logout, cambio carriera).
    final int tabRichiesta = StudentShell.rotteTab.indexOf(settings.name ?? '');
    if (tabRichiesta >= 0) {
      return PageRouteBuilder(
        settings: settings,
        pageBuilder: (context, _, __) => StudentShell(tabIniziale: tabRichiesta),
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      );
    }

    // Stessa cosa per l'area docente: vedi ProfessorShell.
    final int tabProfRichiesta =
        ProfessorShell.rotteTab.indexOf(settings.name ?? '');
    if (tabProfRichiesta >= 0) {
      return PageRouteBuilder(
        settings: settings,
        pageBuilder: (context, _, __) =>
            ProfessorShell(tabIniziale: tabProfRichiesta),
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      );
    }

    final WidgetBuilder? builder = routes[settings.name];
    if (builder == null) return null;

    return PageRouteBuilder(
      settings: settings,
      // Transizione piu' corta e senza ingrandimento: lo "scale" faceva
      // respirare anche la barra in basso, e un elemento che dovrebbe
      // stare fermo che si muove viene letto dall'occhio come instabilita'.
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final entra = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutQuint,
          reverseCurve: Curves.easeInQuad,
        );
        final esce = CurvedAnimation(
          parent: secondaryAnimation,
          curve: Curves.easeOutQuint,
          reverseCurve: Curves.easeInQuad,
        );

        // Dissolvenza incrociata con uno scivolamento minimo. Niente
        // ScaleTransition: era quello a far "pulsare" la tab bar a ogni
        // cambio di schermata.
        return FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0).animate(esce),
          child: FadeTransition(
            opacity: entra,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.012),
                end: Offset.zero,
              ).animate(entra),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
