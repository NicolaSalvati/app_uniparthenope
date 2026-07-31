import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/controller/auth_controller.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';

class CustomCareerSelectionDialog extends StatelessWidget {
  final List<Map<String, dynamic>> careers;
  const CustomCareerSelectionDialog({super.key, required this.careers});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Dialog(
      insetPadding: const EdgeInsets.fromLTRB(16, 54, 16, 28),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 390, maxHeight: height - 82),
        child: Material(
          color: AppColors.canvasColor,
          elevation: 20,
          shadowColor: AppColors.inkColor.withValues(alpha: .25),
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                height: 130,
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF12405F),
                      Color(0xFF1B4D72),
                      Color(0xFF4A8FBE),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Image.asset('assets/logoWhite.png'),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: .14),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.close_rounded, size: 19),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      AppLocalizations.of(context)
                          .translate('student_area_label'),
                      style: TextStyle(
                        fontSize: 9,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryMidColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppLocalizations.of(context).translate('select_career'),
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
                  children: [
                    ...List.generate(
                      careers.length,
                      (index) => _CareerCard(
                        career: careers[index],
                        primary: index == 0,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.primaryPaleColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 17,
                            color: AppColors.primaryDarkColor,
                          ),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)
                                  .translate('career_selector_hint'),
                              style: TextStyle(
                                fontSize: 10.5,
                                height: 1.4,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CareerCard extends StatelessWidget {
  final Map<String, dynamic> career;
  final bool primary;
  const _CareerCard({required this.career, required this.primary});

  @override
  Widget build(BuildContext context) {
    final status = (career['staStuDes'] ?? '').toString();
    final active = status.toLowerCase().contains('attiv');
    final name = (career['cdsDes'] ??
            AppLocalizations.of(context).translate('home_degree_fallback'))
        .toString();
    final matricola = (career['matricola'] ?? '—').toString();
    final year = career['dettaglioTratto']?['annoCorso']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Material(
        color: AppColors.canvasColor,
        elevation: 0,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.pop(
            context,
            AuthController.buildCareerSelectionKey(career),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.lineColor),
              boxShadow: [
                BoxShadow(
                  color: AppColors.inkColor.withValues(alpha: .07),
                  blurRadius: 15,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.primaryPaleColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.school_outlined,
                    size: 22,
                    color: AppColors.primaryDarkColor,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 15,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkColor,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '${AppLocalizations.of(context).translate('studentid')} $matricola',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 7,
                        runSpacing: 6,
                        children: [
                          StudentPill(
                            active
                                ? AppLocalizations.of(context)
                                    .translate('career_active_status')
                                : (status.isEmpty
                                    ? AppLocalizations.of(context)
                                        .translate('career')
                                    : status),
                            green: active,
                            coral: !active && status.isNotEmpty,
                          ),
                          if (year.isNotEmpty)
                            StudentPill(
                                '$year${AppLocalizations.of(context).translate('year_ordinal_suffix')}'),
                          if (primary)
                            StudentPill(AppLocalizations.of(context)
                                .translate('default_career_label')),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primaryDarkColor,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
