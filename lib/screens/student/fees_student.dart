import 'package:flutter/material.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/navbar.dart';
import '../../widget/ServicesWidget/TaxWidget/student_fees_list.dart';

class FeesUniStudentPage extends StatefulWidget {
  const FeesUniStudentPage({super.key});

  @override
  State<FeesUniStudentPage> createState() => _FeesUniStudentState();
}

class _FeesUniStudentState extends State<FeesUniStudentPage>
    with SingleTickerProviderStateMixin {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      extendBody: true,
      appBar: NavbarComponent(),
      body: FeesStudent(),
      bottomNavigationBar: BottomNavBarComponent(),
    );
  }
}
