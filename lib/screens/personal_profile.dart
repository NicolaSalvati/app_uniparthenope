import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_shell.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Profilo studente fedele al mockup: dock bianco con foto, matricola e
/// pulsante QR che porta alla Student Card, riga di azioni rapide, segmented
/// Personali/Accademiche e card grandi con icona in alto.
class PersonalProfilePage extends StatefulWidget {
  const PersonalProfilePage({super.key});

  @override
  State<PersonalProfilePage> createState() => _PersonalProfilePageState();
}

class _PersonalProfilePageState extends State<PersonalProfilePage> {
  int _tab = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BottomNavBarProvider>().updateIndex(4);
    });
  }

  void _messaggio(String testo) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryDarkColor,
        content: Text(testo),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Copia il valore negli appunti mostrando conferma.
  void _copia(String etichetta, String? valore) {
    if (valore == null || valore.trim().isEmpty) {
      _messaggio(
          '$etichetta ${AppLocalizations.of(context).translate('value_not_available_suffix')}');
      return;
    }
    Clipboard.setData(ClipboardData(text: valore.trim()));
    _messaggio(
        '$etichetta ${AppLocalizations.of(context).translate('copied_label_suffix')} ${valore.trim()}');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.authenticatedUser?.user;
    final anagrafe = auth.anagrafeUser;
    final career = auth.selectedCareer ?? const <String, dynamic>{};
    if (user == null) return const StudentFrame(child: StudentLoading());

    final nome = (anagrafe?.nome ?? user.firstName ?? '').trim();
    final cognome = (anagrafe?.cognome ?? user.lastName ?? '').trim();
    final fullName = '$nome $cognome'.trim();
    final matricola = career['matricola']?.toString() ?? '\u2014';
    final telefono = anagrafe?.telRes;
    final email = anagrafe?.emailAte ?? anagrafe?.email;

    final now = DateTime.now();
    final inizio = now.month >= 9 ? now.year : now.year - 1;
    final aa = '$inizio/${((inizio + 1) % 100).toString().padLeft(2, '0')}';

    final dettaglio = career['dettaglioTratto'];

    final personali = <Widget>[
      _cardGrande(Icons.badge_outlined,
          AppLocalizations.of(context).translate('cf_label'),
          anagrafe?.codFis ?? user.codFis),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(Icons.cake_outlined,
                AppLocalizations.of(context).translate('dob_label'),
                anagrafe?.dataNascita?.split(' ').first),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(Icons.flag_outlined,
                AppLocalizations.of(context).translate('nationality_label'),
                anagrafe?.desCittadinanza ??
                    AppLocalizations.of(context).translate('italy_label')),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _cardGrande(
        Icons.smartphone_rounded,
        AppLocalizations.of(context).translate('phone_label'),
        telefono,
        chip: (telefono != null && telefono.trim().isNotEmpty)
            ? AppLocalizations.of(context).translate('verified_chip_label')
            : null,
      ),
      const SizedBox(height: 12),
      _cardGrande(Icons.alternate_email_rounded,
          AppLocalizations.of(context).translate('university_email_label'),
          email),
      const SizedBox(height: 12),
      _cardGrande(Icons.mail_outline_rounded,
          AppLocalizations.of(context).translate('personal_email_label'),
          anagrafe?.email),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(
              Icons.wc_rounded,
              AppLocalizations.of(context).translate('gender_label'),
              (anagrafe?.sesso ?? '').toUpperCase() == 'M'
                  ? AppLocalizations.of(context).translate('male_label')
                  : (anagrafe?.sesso ?? '').toUpperCase() == 'F'
                      ? AppLocalizations.of(context)
                          .translate('female_label')
                      : anagrafe?.sesso,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(Icons.person_pin_rounded,
                AppLocalizations.of(context).translate('profile_label'),
                anagrafe?.ruolo),
          ),
        ],
      ),
    ];

    final accademiche = <Widget>[
      _cardGrande(Icons.school_outlined,
          AppLocalizations.of(context).translate('course_label'),
          career['cdsDes']?.toString()),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(Icons.confirmation_number_outlined,
                AppLocalizations.of(context).translate('student_id_label'),
                matricola),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(
              Icons.timeline_rounded,
              AppLocalizations.of(context).translate('year_of_course_label'),
              dettaglio is Map && dettaglio['annoCorso'] != null
                  ? '${dettaglio['annoCorso']}\u00b0'
                  : null,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(Icons.verified_outlined,
                AppLocalizations.of(context).translate('career_status_label'),
                career['staStuDes']?.toString()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(Icons.calendar_month_outlined,
                AppLocalizations.of(context).translate('academic_year_label'),
                aa),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _cardGrande(Icons.account_balance_outlined,
          AppLocalizations.of(context).translate('department_label'),
          career['facDes']?.toString()),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(
              Icons.hourglass_bottom_rounded,
              AppLocalizations.of(context).translate('course_duration_label'),
              dettaglio is Map && dettaglio['durataAnni'] != null
                  ? '${dettaglio['durataAnni']} ${AppLocalizations.of(context).translate('years_suffix')}'
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(
              Icons.how_to_reg_outlined,
              AppLocalizations.of(context)
                  .translate('enrollment_status_label'),
              dettaglio is Map
                  ? dettaglio['statoIscrDes']?.toString()
                  : null,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _cardGrande(
        Icons.tag_rounded,
        AppLocalizations.of(context).translate('student_identifier_label'),
        career['stuId']?.toString(),
      ),
    ];

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          StudentHero(
            eyebrow: AppLocalizations.of(context)
                .translate('menu_eyebrow_student_area'),
            title: AppLocalizations.of(context).translate('personal_profile'),
            bottomSpace: 40,
            // La freccia torna alla home (sezione raggiunta direttamente).
          ),

          // -------------------- dock identita' --------------------
          StudentDock(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.canvasColor,
                    border: Border.all(
                        color: AppColors.primaryPaleColor, width: 3),
                    boxShadow: studentShadowSm,
                  ),
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.primaryPaleColor,
                    backgroundImage: studentProfileProvider(auth.profileImage),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName.isEmpty
                            ? AppLocalizations.of(context)
                                .translate('home_student_fallback')
                            : fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: displayStyle(
                          size: 17,
                          weight: FontWeight.w700,
                          color: AppColors.primaryDarkColor,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppLocalizations.of(context)
                            .translate('student_id_label')
                            .toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        matricola,
                        style: displayStyle(
                          size: 15,
                          weight: FontWeight.w700,
                          color: AppColors.primaryDarkColor,
                        ),
                      ),
                    ],
                  ),
                ),
                // Il QR porta direttamente alla Student Card.
                GestureDetector(
                  // Tab della shell: si accende la voce, non si impila
                  // un'altra copia della tessera sopra il profilo.
                  onTap: () => apriTabStudente(context, '/qrCodePage'),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPaleColor,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.qr_code_2_rounded,
                        size: 24, color: AppColors.primaryColor),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // -------------------- azioni rapide --------------------
                Row(
                  children: [
                    Expanded(
                      child: _azione(
                          Icons.call_outlined,
                          AppLocalizations.of(context)
                              .translate('call_action_label'),
                          () => _copia(
                              AppLocalizations.of(context)
                                  .translate('number_label'),
                              telefono)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _azione(
                          Icons.mail_outline_rounded,
                          AppLocalizations.of(context)
                              .translate('email_label'),
                          () => _copia(
                              AppLocalizations.of(context)
                                  .translate('email_label'),
                              email)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _azione(
                          Icons.home_outlined,
                          AppLocalizations.of(context)
                              .translate('residence_label'),
                          () => _messaggio(AppLocalizations.of(context)
                              .translate('residence_update_message'))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _azione(
                          Icons.settings_outlined,
                          AppLocalizations.of(context)
                              .translate('settings_label'),
                          () => Navigator.pushNamed(context, '/infoAppPage')),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                StudentSegmented(
                  items: [
                    AppLocalizations.of(context).translate('personal_label'),
                    AppLocalizations.of(context).translate('career_label'),
                  ],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 18),

                ...(_tab == 0 ? personali : accademiche),

                const SizedBox(height: 18),
                StudentNote(
                  AppLocalizations.of(context).translate('student_note_text'),
                  bold: AppLocalizations.of(context)
                      .translate('student_note_bold_recapiti'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Azione quadrata della riga sotto il dock.
  Widget _azione(IconData icona, String etichetta, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.canvasColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.lineColor),
            boxShadow: studentShadowSm,
          ),
          child: Column(
            children: [
              Icon(icona, size: 19, color: AppColors.primaryDarkColor),
              const SizedBox(height: 8),
              Text(
                etichetta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      );

  /// Card: icona accanto alle info (non piu' sopra) cosi' la card e' piu'
  /// bassa e compatta. Row+Expanded si adatta da solo alla larghezza
  /// disponibile \u2014 che la card sia a tutta larghezza o meta' (le coppie
  /// affiancate con Expanded) \u2014 niente di fisso legato al dispositivo.
  /// [valore] resta su max 2 righe: due card affiancate in una Row devono
  /// restare della stessa altezza anche se un valore e' molto piu' lungo
  /// dell'altro.
  Widget _cardGrande(IconData icona, String etichetta, String? valore,
          {String? chip}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.lineColor),
          boxShadow: studentShadowSm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primaryPaleColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icona, size: 19, color: AppColors.primaryColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          etichetta.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ),
                      if (chip != null) ...[
                        const SizedBox(width: 8),
                        StudentPill(chip,
                            green: true, icon: Icons.check_rounded),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    (valore == null || valore.trim().isEmpty)
                        ? '\u2014'
                        : valore.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(
                      size: 15,
                      weight: FontWeight.w700,
                      color: AppColors.inkColor,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
