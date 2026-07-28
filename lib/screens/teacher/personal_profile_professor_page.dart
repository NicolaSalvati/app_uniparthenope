import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/professor_provider.dart';
import 'package:appuniparthenope/utilityFunctions/professor_utils_function.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Profilo del docente: speculare al profilo studente (dock con foto e QR,
/// azioni rapide, segmented Personali/Professionali), con i dati che il
/// docente ha davvero al posto di quelli di carriera studentesca.
class PersonalProfileProfessorPage extends StatefulWidget {
  const PersonalProfileProfessorPage({super.key});

  @override
  State<PersonalProfileProfessorPage> createState() =>
      _PersonalProfileProfessorPageState();
}

class _PersonalProfileProfessorPageState
    extends State<PersonalProfileProfessorPage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().authenticatedUser?.user;
      if (user == null) return;
      ProfessorUtils.professorSession(context, user);
      ProfessorUtils.allCourseProfessor(context, user);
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

  void _copia(String etichetta, String? valore) {
    if (valore == null || valore.trim().isEmpty) {
      _messaggio('$etichetta non disponibile');
      return;
    }
    Clipboard.setData(ClipboardData(text: valore.trim()));
    _messaggio('$etichetta copiato: ${valore.trim()}');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final professorData = context.watch<ProfessorDataProvider>();
    final user = auth.authenticatedUser?.user;
    final anagrafe = auth.anagrafeUser;
    if (user == null) return const StudentFrame(child: StudentLoading());

    final nome = (anagrafe?.nome ?? user.firstName ?? '').trim();
    final cognome = (anagrafe?.cognome ?? user.lastName ?? '').trim();
    final fullName = toCamelCase('$nome $cognome'.trim());
    final docenteId = user.docenteId?.toString() ?? user.id?.toString() ?? '—';
    final telefono = anagrafe?.telRes;
    final email = anagrafe?.emailAte ?? anagrafe?.email;

    final session = professorData.profSession;
    final corsi = professorData.allCourseProfessor;

    final personali = <Widget>[
      _cardGrande(Icons.badge_outlined, 'Codice fiscale',
          anagrafe?.codFis ?? user.codFis),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(Icons.cake_outlined, 'Data di nascita',
                anagrafe?.dataNascita?.split(' ').first),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(Icons.flag_outlined, 'Nazionalità',
                anagrafe?.desCittadinanza ?? 'Italia'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _cardGrande(
        Icons.smartphone_rounded,
        'Cellulare',
        telefono,
        chip: (telefono != null && telefono.trim().isNotEmpty)
            ? 'verificato'
            : null,
      ),
      const SizedBox(height: 12),
      _cardGrande(Icons.alternate_email_rounded, 'Email di ateneo', email),
      const SizedBox(height: 12),
      _cardGrande(
          Icons.mail_outline_rounded, 'Email personale', anagrafe?.email),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(
              Icons.wc_rounded,
              'Sesso',
              (anagrafe?.sesso ?? '').toUpperCase() == 'M'
                  ? 'Maschile'
                  : (anagrafe?.sesso ?? '').toUpperCase() == 'F'
                      ? 'Femminile'
                      : anagrafe?.sesso,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(
                Icons.person_pin_rounded, 'Profilo', anagrafe?.ruolo),
          ),
        ],
      ),
    ];

    final professionali = <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(Icons.tag_rounded, 'ID docente', docenteId),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(Icons.person_pin_rounded, 'Ruolo', 'Docente'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _cardGrande(
        Icons.calendar_month_outlined,
        'Sessione corrente',
        session == null
            ? null
            : '${session.semDes ?? ''} ${session.aaCurr ?? ''}'.trim(),
      ),
      const SizedBox(height: 12),
      _cardGrande(
        Icons.menu_book_outlined,
        'Corsi assegnati',
        corsi == null ? null : '${corsi.length}',
      ),
    ];

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const StudentHero(
            eyebrow: 'Area docente',
            title: 'Il tuo profilo',
            bottomSpace: 40,
          ),
          StudentDock(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border:
                        Border.all(color: AppColors.primaryPaleColor, width: 3),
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
                        fullName.isEmpty ? 'Docente' : fullName,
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
                      const Text(
                        'ID DOCENTE',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        docenteId,
                        style: displayStyle(
                          size: 15,
                          weight: FontWeight.w700,
                          color: AppColors.primaryDarkColor,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/qrCodeProfessor'),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPaleColor,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.qr_code_2_rounded,
                        size: 24, color: AppColors.primaryDarkColor),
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
                Row(
                  children: [
                    Expanded(
                      child: _azione(Icons.call_outlined, 'Chiama',
                          () => _copia('Numero', telefono)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _azione(Icons.mail_outline_rounded, 'Email',
                          () => _copia('Email', email)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _azione(
                          Icons.contact_page_outlined,
                          'Tessera',
                          () =>
                              Navigator.pushNamed(context, '/qrCodeProfessor')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _azione(Icons.settings_outlined, 'Impostazioni',
                          () => Navigator.pushNamed(context, '/infoAppPage')),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                StudentSegmented(
                  items: const ['Personali', 'Professionali'],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 18),
                ...(_tab == 0 ? personali : professionali),
                const SizedBox(height: 18),
                const StudentNote(
                  'si aggiornano dall’app; nome, codice fiscale e data di '
                  'nascita solo tramite gli uffici competenti.',
                  bold: 'Recapiti e residenza',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _azione(IconData icona, String etichetta, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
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
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _cardGrande(IconData icona, String etichetta, String? valore,
          {String? chip}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.lineColor),
          boxShadow: studentShadowSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primaryPaleColor,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icona, size: 20, color: AppColors.primaryDarkColor),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Flexible(
                  child: Text(
                    etichetta.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ),
                if (chip != null) ...[
                  const SizedBox(width: 8),
                  StudentPill(chip, green: true, icon: Icons.check_rounded),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              (valore == null || valore.trim().isEmpty) ? '—' : valore.trim(),
              style: displayStyle(
                size: 16,
                weight: FontWeight.w700,
                color: AppColors.primaryDarkColor,
                height: 1.3,
              ),
            ),
          ],
        ),
      );
}
