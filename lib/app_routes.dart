import 'package:appuniparthenope/screens/info_app_page.dart';
import 'package:appuniparthenope/screens/dottorandi/home_phd.dart';
import 'package:appuniparthenope/screens/personal_card_page.dart';
import 'package:appuniparthenope/screens/pta/library_home.dart';
import 'package:appuniparthenope/screens/home.dart';
import 'package:appuniparthenope/screens/pta/home_pta.dart';
import 'package:appuniparthenope/screens/pta/libraryService/registration_form.dart';
import 'package:appuniparthenope/screens/pta/libraryService/view_all_access.dart';
import 'package:appuniparthenope/screens/resturant/home_restaurant.dart';
import 'package:appuniparthenope/screens/student/check_appello.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/screens/student/course_student.dart';
import 'package:appuniparthenope/screens/weather_page.dart';
import 'package:appuniparthenope/screens/student/career_student.dart';
import 'package:appuniparthenope/screens/student/career_selector_page.dart';
import 'package:appuniparthenope/screens/student/reservation_student.dart';
import 'package:appuniparthenope/widget/ServicesWidget/CourseWidget/professor/sessions_available_professor_courses.dart';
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
  static const String checkappelloStudent = '/checkappelloStudent';
  static const String listaAppelliStudent = '/listaAppelliStudent';
  static const String careerSelector = '/careerSelector';

  //Teachers roots
  static const String classroomTeachers = '/classroomTeachers';
  static const String eventsTeachers = '/eventsTeachers';
  static const String courseTeachers = '/courseTeachers';
  static const String sessionsAvailableProfessorCourses = '/sessAvProfCourses';
  static const String homeProfessor = '/homeProfessor';
  static const String auleProfessor = '/auleProfessor';
  static const String corsiProfessor = '/corsiProfessor';
  static const String eventiProfessor = '/eventiProfessor';
  static const String qrCodeProfessor = '/qrCodeProfessor';
  static const String profileProfessor = '/profileProfessor';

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
    checkappelloStudent: (context) => const CheckAppelloPage(),
    listaAppelliStudent: (context) => const ListaAppelliPage(),
    courseStudent: (context) => const CourseStudentPage(),
    careerSelector: (context) => const CareerSelectorPage(),
    feesStudent: (context) => const FeesUniStudentPage(),
    watherPage: (context) => const WeatherUniPage(),

    //Teachers roots
    classroomTeachers: (context) => const ClassroomTeacherPage(),
    eventsTeachers: (context) => const EventsTeachersPage(),
    courseTeachers: (context) => const CoursesTeachersPage(),
    sessionsAvailableProfessorCourses: (context) =>
        const SessionsAvailableProfessorCourses(),
    homeProfessor: (context) => const HomeProfessorPage(),
    auleProfessor: (context) => const AuleProfessorPage(),
    corsiProfessor: (context) => const CorsiProfessorPage(),
    eventiProfessor: (context) => const EventiProfessorPage(),
    qrCodeProfessor: (context) => const PersonalCardProfessorPage(),
    profileProfessor: (context) => const PersonalProfileProfessorPage(),

    //Library roots
    libraryPage: (context) => const LibraryPage(),
    registrationLibrary: (context) => const RegistrationForm(),
    viewAllAccessLibrary: (context) => const AccessLogsTable(),
  };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    if (settings.name == home) {
      return PageRouteBuilder(
        settings: settings,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomePage(),
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );

          final slide = Tween<Offset>(
            begin: const Offset(0, 0.05),
            end: Offset.zero,
          ).animate(curved);

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: slide,
              child: child,
            ),
          );
        },
      );
    }

    return null;
  }
}
