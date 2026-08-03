import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar_pta.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../provider/auth_provider.dart';
import '../../widget/custom_loading_indicator.dart';
import '../../widget/ServicesWidget/RoomWidget/area_dropdown.dart';
import '../../widget/ServicesWidget/RoomWidget/room_list.dart';
import '../../widget/bottom_nav_bar_prof.dart';
import '../../widget/navbar.dart';
import 'package:appuniparthenope/model/teacherService/room_data.dart';
import '../../main.dart';
import '../../utilityFunctions/student_utils_function.dart';

class ClassroomTeacherPage extends StatefulWidget {
  const ClassroomTeacherPage({super.key});

  @override
  State<ClassroomTeacherPage> createState() => _ClassroomTeacherPageState();
}

class _ClassroomTeacherPageState extends State<ClassroomTeacherPage> {
  String _selectedArea = '...seleziona Ateneo...';
  List<AllTodayRooms>? _allRooms = [];
  List<AllTodayRooms>? _filteredRooms = [];
  bool _isLoading = true;
  bool _isFilterSelected = false;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  @override
  Widget build(BuildContext context) {
    final authenticatedUser =
        Provider.of<AuthProvider>(context, listen: false).authenticatedUser;

    return Scaffold(
      // Il contenuto passa dietro la barra di vetro: senza questo la
      // rifrazione non avrebbe nulla da piegare.
      extendBody: true,
      appBar: NavbarComponent(
        role: authenticatedUser!.user.grpDes.toString(),
      ),
      body: Container(
        color: AppColors.canvasColor,
        child: Center(
          child: Column(
            children: [
              const SizedBox(height: 20),
              Text(
                AppLocalizations.of(context).translate('classroom_label'),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              Divider(
                color: AppColors.primaryColor,
                thickness: 2.5,
                indent: 70,
                endIndent: 70,
              ),
              const SizedBox(height: 20),
              Container(
                height: 50,
                width: 250,
                color: AppColors.backgroundColor,
                child: AreaDropdown(
                  selectedArea: _selectedArea,
                  onChanged: _onAreaChanged,
                ),
              ),
              const SizedBox(height: 15),
              Expanded(
                child: _isLoading
                    ? CustomLoadingIndicator(
                        text: AppLocalizations.of(context)
                            .translate('loading_classroom'),
                        slowText: AppLocalizations.of(context)
                            .translate('loading_classroom_slow'),
                        myColor: AppColors.primaryColor,
                      )
                    : _isFilterSelected
                        ? RoomsList(
                            rooms: _filteredRooms!,
                            selectedArea: _selectedArea,
                          )
                        : Padding(
                            padding: const EdgeInsets.all(25.0),
                            child: Text(
                              AppLocalizations.of(context)
                                  .translate('select_classroom_label'),
                              style: TextStyle(
                                color: AppColors.primaryColor,
                                fontSize: 16,
                              ),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: authenticatedUser.user.grpDes == 'Docenti'
          ? const BottomNavBarProfComponent()
          : const BottomNavBarPTAComponent(),
    );
  }

  void _loadRooms() async {
    try {
      final rooms = await StudentUtils.allRooms(context);
      if (!mounted) return;
      setState(() {
        _allRooms = rooms;
        _filteredRooms = rooms;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${AppLocalizations.of(context).translate('error_loading_classrooms')}: $error'),
        ),
      );
    }
  }

  void _onAreaChanged(String? newValue) {
    setState(() {
      _selectedArea = newValue!;
      _isFilterSelected = true;
      _filterRooms();
    });
  }

  void _filterRooms() {
    if (_allRooms == null) return;

    setState(() {
      _filteredRooms = _allRooms!.where((room) {
        final areaMatch = room.area == _selectedArea ||
            _selectedArea == '...seleziona Ateneo...';

        return areaMatch;
      }).toList();
    });
  }
}
