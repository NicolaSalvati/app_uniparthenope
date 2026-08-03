import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../main.dart';
import '../../provider/professor_provider.dart';
import '../../widget/ServicesWidget/CourseWidget/professor/course_list_view.dart';
import '../../widget/bottom_nav_bar_prof.dart';
import '../../widget/navbar.dart';

class CoursesTeachersPage extends StatefulWidget {
  const CoursesTeachersPage({super.key});

  @override
  State<CoursesTeachersPage> createState() => _CoursesTeachersPageState();
}

class _CoursesTeachersPageState extends State<CoursesTeachersPage> {
  @override
  Widget build(BuildContext context) {
    final session =
        Provider.of<ProfessorDataProvider>(context, listen: false).profSession;

    return Scaffold(
      // Il contenuto passa dietro la barra di vetro: senza questo la
      // rifrazione non avrebbe nulla da piegare.
      extendBody: true,
      appBar: const NavbarComponent(),
      body: Container(
        color: AppColors.canvasColor,
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: Text(
                AppLocalizations.of(context).translate('courses_prof_label'),
                style: TextStyle(
                    color: AppColors.primaryColor,
                    fontSize: 25,
                    fontWeight: FontWeight.bold),
              ),
            ),
            Center(
              child: Divider(
                color: AppColors.primaryColor,
                height: 10,
                thickness: 2,
                indent: 100,
                endIndent: 100,
              ),
            ),
            const SizedBox(height: 10),
            if (session != null) ...[
              Center(
                child: Column(
                  children: [
                    Text(
                      session.semDes.toString(),
                      style: TextStyle(
                          color: AppColors.primaryColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      session.aaCurr.toString(),
                      style: TextStyle(
                          color: AppColors.primaryColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            const Expanded(
              child: CourseListProfessorWidget(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBarProfComponent(),
    );
  }
}
