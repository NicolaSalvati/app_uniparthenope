import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io' show Platform;
import 'package:flutter/services.dart' show rootBundle;
import 'package:yaml/yaml.dart';
import '../provider/auth_provider.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';
import '../widget/redesign/hero_header.dart';
import '../widget/redesign/r_nav_router.dart';
import '../widget/redesign/r_navbar.dart';

class InfoAppPage extends StatefulWidget {
  const InfoAppPage({super.key});

  @override
  State<InfoAppPage> createState() => _InfoAppPageState();
}

class _InfoAppPageState extends State<InfoAppPage> {
  static const String _supportEmail = 'developer@uniparthenope.it';

  Future<String> _getAppVersion() async {
    try {
      final yamlString = await rootBundle.loadString('pubspec.yaml');
      final yaml = loadYaml(yamlString);
      final version = yaml['version']?.toString() ?? 'Unknown version';
      return version.split('+')[0];
    } catch (e) {
      return 'Unknown version';
    }
  }

  @override
  Widget build(BuildContext context) {
    final authenticatedUser = Provider.of<AuthProvider>(context, listen: false)
        .authenticatedUser!
        .user;

    return FutureBuilder<String>(
      future: _getAppVersion(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: RColors.parchment,
            body: Center(
              child: CircularProgressIndicator(color: RColors.azzurroDeep),
            ),
          );
        }

        final versionApp = snapshot.data ?? '—';

        return Scaffold(
          backgroundColor: RColors.parchment,
          extendBody: true,
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RHeroHeader(
                  eyebrow: 'Area studente',
                  title: 'Informazioni App',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Transform.translate(
                  offset: const Offset(0, -20),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: RColors.card,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: RColors.shadow,
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: RColors.gold, width: 1.5),
                          ),
                          child: Image.asset('assets/logo.png'),
                        ),
                        const SizedBox(height: 12),
                        Text('app@Uniparthenope',
                            style:
                                RText.fraunces(size: 18, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('Versione $versionApp',
                            style: RText.sans(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: RColors.inkSoft)),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('TEAM',
                          style: RText.sans(
                              size: 10.5,
                              weight: FontWeight.w700,
                              color: RColors.gold,
                              letterSpacing: 1.1)),
                      const SizedBox(height: 12),
                      const DeveloperInfo(
                        name: 'Raffaele Montella',
                        asset: 'assets/team/team_leader.jpg',
                        role: 'Team leader',
                      ),
                      const SizedBox(height: 10),
                      const DeveloperInfo(
                        name: 'Carmine Coppola',
                        asset: 'assets/team/cc.jpeg',
                        role: 'Developer',
                      ),
                      const SizedBox(height: 26),
                      InkWell(
                        onTap: () =>
                            _openIssueReportSheet(authenticatedUser, versionApp),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: RColors.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: RColors.line),
                            boxShadow: RColors.shadow,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: RColors.azzurroPale,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Icon(Icons.email_outlined,
                                    color: RColors.azzurroDeep, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        AppLocalizations.of(context)
                                            .translate('contact'),
                                        style: RText.fraunces(
                                            size: 14,
                                            weight: FontWeight.w600)),
                                    const SizedBox(height: 2),
                                    Text(_supportEmail,
                                        style: RText.sans(
                                            size: 11,
                                            color: RColors.inkSoft)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 18, color: RColors.inkSoft),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: MediaQuery.paddingOf(context).bottom + 90),
              ],
            ),
          ),
          bottomNavigationBar: RNavBar(
            current: null,
            onTap: (tab) => handleRNavTap(context, null, tab),
          ),
        );
      },
    );
  }

  Future<void> _openIssueReportSheet(
      dynamic authenticatedUser, String versioneApp) async {
    final localizations = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final expectedBehaviorController = TextEditingController();
    final actualBehaviorController = TextEditingController();
    String severity = 'medium';
    bool includeTechnicalDetails = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 640),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: RColors.parchment,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: RColors.shadow,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: RColors.heroGradient,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localizations.translate('report_problem_title'),
                              style: RText.fraunces(
                                  size: 17,
                                  weight: FontWeight.w600,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              localizations.translate('report_problem_subtitle'),
                              style: RText.sans(
                                  size: 12,
                                  color: Colors.white.withValues(alpha: 0.85)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildReportField(
                        controller: titleController,
                        label: localizations.translate('problem_title_label'),
                        icon: Icons.title_rounded,
                        minLines: 1,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 14),
                      _buildReportField(
                        controller: descriptionController,
                        label: localizations
                            .translate('problem_description_label'),
                        icon: Icons.description_outlined,
                        minLines: 4,
                        maxLines: 6,
                      ),
                      const SizedBox(height: 14),
                      _buildReportField(
                        controller: expectedBehaviorController,
                        label:
                            localizations.translate('expected_behavior_label'),
                        icon: Icons.check_circle_outline_rounded,
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: 14),
                      _buildReportField(
                        controller: actualBehaviorController,
                        label: localizations.translate('actual_behavior_label'),
                        icon: Icons.error_outline_rounded,
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: severity,
                        decoration: _reportDecoration(
                          context,
                          localizations.translate('severity_label'),
                          icon: Icons.flag_outlined,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        items: [
                          DropdownMenuItem(
                            value: 'low',
                            child: Text(localizations.translate('severity_low')),
                          ),
                          DropdownMenuItem(
                            value: 'medium',
                            child:
                                Text(localizations.translate('severity_medium')),
                          ),
                          DropdownMenuItem(
                            value: 'high',
                            child:
                                Text(localizations.translate('severity_high')),
                          ),
                          DropdownMenuItem(
                            value: 'blocking',
                            child: Text(
                                localizations.translate('severity_blocking')),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setModalState(() => severity = value);
                          }
                        },
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile.adaptive(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        activeThumbColor: RColors.azzurroDeep,
                        title: Text(
                          localizations.translate('include_technical_details'),
                          style: RText.sans(size: 13, color: RColors.ink),
                        ),
                        value: includeTechnicalDetails,
                        onChanged: (value) {
                          setModalState(
                            () => includeTechnicalDetails = value,
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: Text(
                              localizations.translate('cancel'),
                              style: RText.sans(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: RColors.inkSoft),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: RColors.azzurroDeep,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            onPressed: () async {
                              if (titleController.text.trim().isEmpty ||
                                  descriptionController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      localizations
                                          .translate('fill_required_fields'),
                                    ),
                                  ),
                                );
                                return;
                              }

                              await _sendIssueEmail(
                                authenticatedUser: authenticatedUser,
                                versioneApp: versioneApp,
                                title: titleController.text.trim(),
                                description: descriptionController.text.trim(),
                                expectedBehavior:
                                    expectedBehaviorController.text.trim(),
                                actualBehavior:
                                    actualBehaviorController.text.trim(),
                                severity: severity,
                                includeTechnicalDetails:
                                    includeTechnicalDetails,
                              );

                              if (mounted && sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                            child:
                                Text(localizations.translate('send_report')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    expectedBehaviorController.dispose();
    actualBehaviorController.dispose();
  }

  InputDecoration _reportDecoration(
    BuildContext context,
    String label, {
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: RText.sans(size: 12.5, color: RColors.azzurroDeep),
      prefixIcon: icon == null ? null : Icon(icon, color: RColors.azzurroDeep),
      filled: true,
      fillColor: RColors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: RColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: RColors.line),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: RColors.azzurroDeep, width: 1.4),
      ),
    );
  }

  Widget _buildReportField({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    required int minLines,
    required int maxLines,
  }) {
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      style: RText.sans(size: 13, color: RColors.ink),
      decoration: _reportDecoration(context, label, icon: icon),
    );
  }

  Future<Map<String, String>> _getTechnicalDetails(
      dynamic authenticatedUser, String versioneApp) async {
    final locale = Localizations.localeOf(context);
    final routeName = ModalRoute.of(context)?.settings.name;
    final deviceInfo = DeviceInfoPlugin();

    String platformName = Platform.operatingSystem;
    String deviceName = 'Unknown';
    String osVersion = Platform.operatingSystemVersion;

    if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      platformName = 'iOS';
      deviceName = iosInfo.name;
      osVersion = iosInfo.systemVersion;
    } else if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      platformName = 'Android';
      deviceName = androidInfo.model;
      osVersion = androidInfo.version.release;
    }

    final firstName = authenticatedUser.firstName?.toString() ?? '';
    final lastName = authenticatedUser.lastName?.toString() ?? '';
    final userName = authenticatedUser.user?.toString() ?? '';

    return {
      'appVersion': versioneApp,
      'platform': platformName,
      'osVersion': osVersion,
      'device': deviceName,
      'locale': locale.languageCode,
      'screen': routeName?.isNotEmpty == true
          ? routeName!
          : widget.runtimeType.toString(),
      'timestamp': DateTime.now().toIso8601String(),
      'role': authenticatedUser.grpDes?.toString() ?? '',
      'userName': userName,
      'fullName': '$firstName $lastName'.trim(),
    };
  }

  Future<void> _sendIssueEmail({
    required dynamic authenticatedUser,
    required String versioneApp,
    required String title,
    required String description,
    required String expectedBehavior,
    required String actualBehavior,
    required String severity,
    required bool includeTechnicalDetails,
  }) async {
    final localizations = AppLocalizations.of(context);
    final technicalDetails =
        await _getTechnicalDetails(authenticatedUser, versioneApp);

    final buffer = StringBuffer()
      ..writeln(
        '${localizations.translate('problem_title_label')}: $title',
      )
      ..writeln()
      ..writeln(
        '${localizations.translate('severity_label')}: ${_localizedSeverity(severity)}',
      )
      ..writeln()
      ..writeln(
        '${localizations.translate('problem_description_label')}:',
      )
      ..writeln(description);

    if (expectedBehavior.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('${localizations.translate('expected_behavior_label')}:')
        ..writeln(expectedBehavior);
    }

    if (actualBehavior.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('${localizations.translate('actual_behavior_label')}:')
        ..writeln(actualBehavior);
    }

    if (includeTechnicalDetails) {
      buffer
        ..writeln()
        ..writeln(localizations.translate('technical_details'))
        ..writeln(
          '${localizations.translate('app_version_label')}: ${technicalDetails['appVersion']}',
        )
        ..writeln(
          '${localizations.translate('platform_label')}: ${technicalDetails['platform']}',
        )
        ..writeln(
          '${localizations.translate('os_version_label')}: ${technicalDetails['osVersion']}',
        )
        ..writeln(
          '${localizations.translate('device_label')}: ${technicalDetails['device']}',
        )
        ..writeln(
          '${localizations.translate('language_label')}: ${technicalDetails['locale']}',
        )
        ..writeln(
          '${localizations.translate('current_screen_label')}: ${technicalDetails['screen']}',
        )
        ..writeln(
          '${localizations.translate('user_label')}: ${technicalDetails['fullName']}',
        )
        ..writeln(
          '${localizations.translate('username_label')}: ${technicalDetails['userName']}',
        )
        ..writeln(
          '${localizations.translate('role_label')}: ${technicalDetails['role']}',
        )
        ..writeln(
          '${localizations.translate('report_date_label')}: ${technicalDetails['timestamp']}',
        );
    }

    final subject =
        '${localizations.translate('report_subject_prefix')}: $title';

    final emailUri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(buffer.toString())}',
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
      return;
    }

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          localizations.translate('unable_to_open_email_client'),
        ),
      ),
    );
  }

  String _localizedSeverity(String value) {
    final localizations = AppLocalizations.of(context);
    switch (value) {
      case 'low':
        return localizations.translate('severity_low');
      case 'high':
        return localizations.translate('severity_high');
      case 'blocking':
        return localizations.translate('severity_blocking');
      case 'medium':
      default:
        return localizations.translate('severity_medium');
    }
  }
}

class DeveloperInfo extends StatelessWidget {
  final String name;
  final String role;
  final String asset;

  const DeveloperInfo({
    super.key,
    required this.name,
    required this.asset,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RColors.line),
        boxShadow: RColors.shadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              border: Border.fromBorderSide(
                  BorderSide(color: RColors.gold, width: 1.5)),
            ),
            child: CircleAvatar(
              radius: 30,
              backgroundImage: AssetImage(asset),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: RText.fraunces(size: 14.5, weight: FontWeight.w600)),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: RColors.azzurroPale,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(role,
                      style: RText.sans(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: RColors.azzurroDeep)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
