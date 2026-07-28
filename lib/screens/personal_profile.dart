import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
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
      _messaggio('$etichetta non disponibile');
      return;
    }
    Clipboard.setData(ClipboardData(text: valore.trim()));
    _messaggio('$etichetta copiato: ${valore.trim()}');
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
            child: _cardGrande(Icons.flag_outlined, 'Nazionalit\u00e0',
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
      _cardGrande(Icons.mail_outline_rounded, 'Email personale',
          anagrafe?.email),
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

    final accademiche = <Widget>[
      _cardGrande(Icons.school_outlined, 'Corso di studi',
          career['cdsDes']?.toString()),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(Icons.confirmation_number_outlined,
                'Matricola', matricola),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(
              Icons.timeline_rounded,
              'Anno di corso',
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
            child: _cardGrande(Icons.verified_outlined, 'Stato carriera',
                career['staStuDes']?.toString()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(
                Icons.calendar_month_outlined, 'Anno accademico', aa),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _cardGrande(Icons.account_balance_outlined, 'Dipartimento',
          career['facDes']?.toString()),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _cardGrande(
              Icons.hourglass_bottom_rounded,
              'Durata del corso',
              dettaglio is Map && dettaglio['durataAnni'] != null
                  ? '${dettaglio['durataAnni']} anni'
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _cardGrande(
              Icons.how_to_reg_outlined,
              'Stato iscrizione',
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
        'Identificativo studente',
        career['stuId']?.toString(),
      ),
    ];

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          StudentHero(
            eyebrow: 'Area studente',
            title: 'Il tuo profilo',
            bottomSpace: 40,
            // La freccia riporta al pannello "Menu".
            onBack: () => studentBackToMenu(context),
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
                    color: Colors.white,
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
                        fullName.isEmpty ? 'Studente' : fullName,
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
                        'MATRICOLA',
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
                  onTap: () => Navigator.pushNamed(context, '/qrCodePage'),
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
                // -------------------- azioni rapide --------------------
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
                          Icons.home_outlined,
                          'Residenza',
                          () => _messaggio(
                              'La residenza si aggiorna dalla segreteria')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _azione(
                          Icons.settings_outlined,
                          'Impostazioni',
                          () => Navigator.pushNamed(context, '/infoAppPage')),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                StudentSegmented(
                  items: const ['Personali', 'Accademiche'],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 18),

                ...(_tab == 0 ? personali : accademiche),

                const SizedBox(height: 18),
                const StudentNote(
                  'si aggiornano dall\u2019app; nome, codice fiscale e data di '
                  'nascita solo tramite segreteria studenti.',
                  bold: 'Recapiti e residenza',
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

  /// Card grande: icona quadrata in alto, etichetta piccola, valore serif.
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
              (valore == null || valore.trim().isEmpty)
                  ? '\u2014'
                  : valore.trim(),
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
