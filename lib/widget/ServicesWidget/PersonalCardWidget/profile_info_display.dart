import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';

import 'profile_info_widget.dart';

class ProfileInfoDisplay extends StatelessWidget {
  final int index;

  const ProfileInfoDisplay({super.key, required this.index});

  @override
  Widget build(BuildContext context) {
    final authenticatedUser =
        Provider.of<AuthProvider>(context).authenticatedUser;
    final selectedCareer =
        Provider.of<AuthProvider>(context, listen: false).selectedCareer;
    final userAnagrafe = Provider.of<AuthProvider>(context).anagrafeUser;
    final role = authenticatedUser?.user.grpDes;
    final localizations = AppLocalizations.of(context);
    final title = index == 0
        ? localizations.translate('personal_label')
        : localizations.translate('career_label');
    final bottomSafeSpace = MediaQuery.paddingOf(context).bottom + 112;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FB),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  index == 0 ? Icons.badge_outlined : Icons.school_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDarkColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: bottomSafeSpace),
              child: Column(
                children: [
                  if (userAnagrafe != null && authenticatedUser != null) ...[
                    if (index == 0) ...[
                      ProfileSingleInfoRow(
                        icon: const FaIcon(
                          FontAwesomeIcons.fingerprint,
                          color: AppColors.primaryColor,
                          size: 18,
                        ),
                        label: localizations.translate('cf_label'),
                        value: userAnagrafe.codFis.toString(),
                      ),
                      ProfileSingleInfoRow(
                        icon: const FaIcon(
                          FontAwesomeIcons.calendarDay,
                          color: AppColors.primaryColor,
                          size: 18,
                        ),
                        label: localizations.translate('dob_label'),
                        value: userAnagrafe.dataNascita!.split(" ")[0],
                      ),
                      ProfileSingleInfoRow(
                        icon: const FaIcon(
                          FontAwesomeIcons.flag,
                          color: AppColors.primaryColor,
                          size: 18,
                        ),
                        label: localizations.translate('nationality_label'),
                        value: toCamelCase(userAnagrafe.desCittadinanza ?? ''),
                      ),
                      ProfileSingleInfoRow(
                        icon: const FaIcon(
                          FontAwesomeIcons.phone,
                          color: AppColors.primaryColor,
                          size: 18,
                        ),
                        label: localizations.translate('phone_label'),
                        value: userAnagrafe.telRes.toString(),
                      ),
                    ],
                    if (index == 1) ...[
                      ProfileSingleInfoRow(
                        icon: const FaIcon(
                          FontAwesomeIcons.user,
                          color: AppColors.primaryColor,
                          size: 18,
                        ),
                        label: localizations.translate('username_label'),
                        value: authenticatedUser.user.userId ?? '',
                      ),
                      ProfileSingleInfoRow(
                        icon: const FaIcon(
                          FontAwesomeIcons.userTag,
                          color: AppColors.primaryColor,
                          size: 18,
                        ),
                        label: localizations.translate('role_label'),
                        value: role == 'Studenti'
                            ? (role ?? '')
                            : (userAnagrafe.ruolo ?? ''),
                      ),
                      if (role == 'Studenti' && selectedCareer != null) ...[
                        ProfileSingleInfoRow(
                          icon: const FaIcon(
                            FontAwesomeIcons.hashtag,
                            color: AppColors.primaryColor,
                            size: 18,
                          ),
                          label: localizations.translate('course_id_label'),
                          value: selectedCareer['cdsId'].toString(),
                        ),
                        ProfileSingleInfoRow(
                          icon: const FaIcon(
                            FontAwesomeIcons.bookOpen,
                            color: AppColors.primaryColor,
                            size: 18,
                          ),
                          label: localizations.translate('course_label'),
                          value: toCamelCase(selectedCareer['cdsDes']),
                        ),
                        ProfileSingleInfoRow(
                          icon: const FaIcon(
                            FontAwesomeIcons.envelope,
                            color: AppColors.primaryColor,
                            size: 18,
                          ),
                          label:
                              localizations.translate('university_email_label'),
                          value: userAnagrafe.emailAte ?? '',
                          allowCopy: true,
                        ),
                      ],
                      if (role == 'Docenti') ...[
                        ProfileSingleInfoRow(
                          icon: const FaIcon(
                            FontAwesomeIcons.chalkboardUser,
                            color: AppColors.primaryColor,
                            size: 18,
                          ),
                          label: localizations.translate('teacher_id_label'),
                          value: authenticatedUser.user.docenteId.toString(),
                        ),
                        ProfileSingleInfoRow(
                          icon: const FaIcon(
                            FontAwesomeIcons.layerGroup,
                            color: AppColors.primaryColor,
                            size: 18,
                          ),
                          label: localizations.translate('sector_label'),
                          value: toCamelCase(userAnagrafe.settore.toString()),
                        ),
                        ProfileSingleInfoRow(
                          icon: const FaIcon(
                            FontAwesomeIcons.envelope,
                            color: AppColors.primaryColor,
                            size: 18,
                          ),
                          label:
                              localizations.translate('university_email_label'),
                          value: userAnagrafe.emailAte ?? '',
                          allowCopy: true,
                        ),
                      ],
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String getGenderDescription(String? gender, context) {
    if (gender == 'M') {
      return AppLocalizations.of(context).translate('male_label');
    } else if (gender == 'F') {
      return AppLocalizations.of(context).translate('female_label');
    } else {
      return AppLocalizations.of(context).translate('undefined_gender_label');
    }
  }
}
