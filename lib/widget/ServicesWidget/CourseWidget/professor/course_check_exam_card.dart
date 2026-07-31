import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/teacherService/check_exam_data.dart';
import 'package:appuniparthenope/provider/professor_provider.dart';
import 'package:appuniparthenope/utilityFunctions/professor_utils_function.dart';
import 'package:appuniparthenope/widget/custom_loading_indicator.dart';
import 'package:appuniparthenope/widget/ServicesWidget/CourseWidget/professor/list_student_exam.dart';
import 'package:appuniparthenope/widget/alert_dialog.dart';
import 'package:appuniparthenope/app_localizations.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SingleCheckExamCard extends StatelessWidget {
  final CheckExamInfo course;

  const SingleCheckExamCard({
    super.key,
    required this.course,
  });

  @override
  Widget build(BuildContext context) {
    final selectedCourse =
        Provider.of<ProfessorDataProvider>(context, listen: false)
            .selectedCourse;
    final profSession =
        Provider.of<ProfessorDataProvider>(context, listen: false).profSession;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () async {
          if (selectedCourse != null && profSession != null) {
            try {
              await ProfessorUtils.allStudentListExam(
                  context,
                  selectedCourse.cdsId!.toString(),
                  selectedCourse.adId!.toString(),
                  course.appId!.toString());
              if (!context.mounted) return;

              // Mostra l'overlay con la lista degli studenti
              showDialog(
                context: context,
                builder: (context) => const StudentsOverlay(),
              );
            } catch (e) {
              CustomAlertDialog(
                  title: AppLocalizations.of(context).translate('error'),
                  content: AppLocalizations.of(context)
                      .translate('error_dialog_content_placeholder'),
                  buttonText: AppLocalizations.of(context).translate('close'),
                  color: AppColors.errorColor);
            }
          } else {
            CustomLoadingIndicator(
                text: AppLocalizations.of(context)
                    .translate('loading_student_list'),
                myColor: AppColors.detailsColor);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryColor, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      toCamelCase(course.descrizione),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      course.docenteCompleto.toString(),
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.lightGray,
                      ),
                    ),
                    Text(
                      course.statoDes.toString(),
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.successColor,
                      ),
                    ),
                    Text(
                      '${course.dataInizio.toString()}-${course.dataFine.toString()}',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.lightGray,
                      ),
                    ),
                    Text(
                      'Prenotati: ${course.numIscritti.toString()}',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.detailsColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Text(
                course.dataEsame.toString(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.lightGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
