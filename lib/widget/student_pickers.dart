import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Selettori di data/ora "moderni" per rimpiazzare i picker Material di
/// default (percepiti datati) mantenendo l'identita' visiva del resto
/// dell'app: stesso foglio con maniglia in alto, stessa palette
/// [AppColors], stesse ombre di [StudentCard].
///
/// Pensati inizialmente per il form appelli ma tenuti generici/riusabili
/// da qualunque altra schermata docente/studente abbia bisogno di scegliere
/// una data o un orario.

Future<DateTime?> showStudentDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  bool Function(DateTime)? selectableDayPredicate,
  String? helpText,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _StudentDateSheet(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: selectableDayPredicate,
      helpText: helpText,
    ),
  );
}

Future<TimeOfDay?> showStudentTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _StudentTimeSheet(initialTime: initialTime),
  );
}

class _SheetChrome extends StatelessWidget {
  final String titolo;
  final Widget child;
  final VoidCallback? onConferma;
  final bool confermaAbilitata;

  const _SheetChrome({
    required this.titolo,
    required this.child,
    this.onConferma,
    this.confermaAbilitata = true,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 14, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44, height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.lineColor,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(titolo,
                      style: displayStyle(size: 16, weight: FontWeight.w800)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                      AppLocalizations.of(context).translate('annulla_button'),
                      style: TextStyle(
                          color: AppColors.inkFaint,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: confermaAbilitata ? onConferma : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryDarkColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child:
                    Text(AppLocalizations.of(context).translate('confirm')),
              ),
            ),
          ],
        ),
      );
}

class _StudentDateSheet extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool Function(DateTime)? selectableDayPredicate;
  final String? helpText;

  const _StudentDateSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.selectableDayPredicate,
    this.helpText,
  });

  @override
  State<_StudentDateSheet> createState() => _StudentDateSheetState();
}

class _StudentDateSheetState extends State<_StudentDateSheet> {
  static List<String> _mesi(BuildContext context) {
    final t = AppLocalizations.of(context).translate;
    return [
      t('month_january'), t('month_february'), t('month_march'),
      t('month_april'), t('month_may'), t('month_june'),
      t('month_july'), t('month_august'), t('month_september'),
      t('month_october'), t('month_november'), t('month_december'),
    ];
  }

  static List<String> _giorni(BuildContext context) {
    final t = AppLocalizations.of(context).translate;
    return [
      t('weekday_mon_short'),
      t('weekday_tue_short'),
      t('weekday_wed_short'),
      t('weekday_thu_short'),
      t('weekday_fri_short'),
      t('weekday_sat_short'),
      t('weekday_sun_short'),
    ];
  }

  late DateTime _mese;
  late DateTime? _selezionata;

  @override
  void initState() {
    super.initState();
    _selezionata = widget.initialDate;
    _mese = DateTime(widget.initialDate.year, widget.initialDate.month);
  }

  bool _abilitato(DateTime d) {
    if (d.isBefore(DateTime(widget.firstDate.year, widget.firstDate.month,
        widget.firstDate.day))) {
      return false;
    }
    if (d.isAfter(DateTime(widget.lastDate.year, widget.lastDate.month,
        widget.lastDate.day))) {
      return false;
    }
    return widget.selectableDayPredicate?.call(d) ?? true;
  }

  void _cambiaMese(int delta) {
    setState(() => _mese = DateTime(_mese.year, _mese.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final primoDelMese = DateTime(_mese.year, _mese.month, 1);
    final giorniNelMese = DateTime(_mese.year, _mese.month + 1, 0).day;
    final offset = primoDelMese.weekday - 1; // lun=0
    final oggi = DateTime.now();

    final celle = <Widget>[];
    for (var i = 0; i < offset; i++) {
      celle.add(const SizedBox.shrink());
    }
    for (var giorno = 1; giorno <= giorniNelMese; giorno++) {
      final d = DateTime(_mese.year, _mese.month, giorno);
      final abilitato = _abilitato(d);
      final selezionato = _selezionata != null &&
          d.year == _selezionata!.year &&
          d.month == _selezionata!.month &&
          d.day == _selezionata!.day;
      final oggiStesso = d.year == oggi.year &&
          d.month == oggi.month &&
          d.day == oggi.day;
      celle.add(
        GestureDetector(
          onTap: abilitato ? () => setState(() => _selezionata = d) : null,
          child: Container(
            margin: const EdgeInsets.all(3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selezionato ? AppColors.primaryDarkColor : null,
              shape: BoxShape.circle,
              border: !selezionato && oggiStesso
                  ? Border.all(color: AppColors.primaryDarkColor, width: 1.4)
                  : null,
            ),
            child: Text(
              '$giorno',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selezionato ? FontWeight.w800 : FontWeight.w600,
                color: selezionato
                    ? Colors.white
                    : !abilitato
                        ? AppColors.inkFaint.withValues(alpha: 0.35)
                        : AppColors.inkColor,
              ),
            ),
          ),
        ),
      );
    }

    return _SheetChrome(
      titolo: widget.helpText ??
          AppLocalizations.of(context).translate('select_date_label'),
      confermaAbilitata: _selezionata != null,
      onConferma: () => Navigator.pop(context, _selezionata),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _freccia(Icons.chevron_left_rounded, () => _cambiaMese(-1)),
              Expanded(
                child: Center(
                  child: Text(
                      '${_mesi(context)[_mese.month - 1]} ${_mese.year}',
                      style: displayStyle(size: 14, weight: FontWeight.w700)),
                ),
              ),
              _freccia(Icons.chevron_right_rounded, () => _cambiaMese(1)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final g in _giorni(context))
                Expanded(
                  child: Center(
                    child: Text(g,
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkFaint)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: celle,
          ),
        ],
      ),
    );
  }

  Widget _freccia(IconData icon, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 22, color: AppColors.primaryDarkColor),
        ),
      );
}

class _StudentTimeSheet extends StatefulWidget {
  final TimeOfDay initialTime;
  const _StudentTimeSheet({required this.initialTime});

  @override
  State<_StudentTimeSheet> createState() => _StudentTimeSheetState();
}

class _StudentTimeSheetState extends State<_StudentTimeSheet> {
  late int _ora = widget.initialTime.hour;
  late int _minuto = widget.initialTime.minute;
  late final FixedExtentScrollController _oraCtrl =
      FixedExtentScrollController(initialItem: _ora);
  late final FixedExtentScrollController _minutoCtrl =
      FixedExtentScrollController(initialItem: _minuto);

  @override
  void dispose() {
    _oraCtrl.dispose();
    _minutoCtrl.dispose();
    super.dispose();
  }

  Widget _ruota({
    required int itemCount,
    required FixedExtentScrollController controller,
    required void Function(int) onChanged,
    required String Function(int) etichetta,
  }) =>
      SizedBox(
        width: 84,
        height: 160,
        child: CupertinoTheme(
          data: CupertinoThemeData(
            textTheme: CupertinoTextThemeData(
              dateTimePickerTextStyle: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkColor),
            ),
          ),
          child: CupertinoPicker(
            scrollController: controller,
            itemExtent: 38,
            diameterRatio: 1.1,
            selectionOverlay: Container(
              decoration: BoxDecoration(
                color: AppColors.primaryPaleColor.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onSelectedItemChanged: onChanged,
            children: [
              for (var i = 0; i < itemCount; i++)
                Center(child: Text(etichetta(i))),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => _SheetChrome(
        titolo: AppLocalizations.of(context).translate('select_time_label'),
        onConferma: () =>
            Navigator.pop(context, TimeOfDay(hour: _ora, minute: _minuto)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ruota(
              itemCount: 24,
              controller: _oraCtrl,
              onChanged: (i) => setState(() => _ora = i),
              etichetta: (i) => i.toString().padLeft(2, '0'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(':',
                  style: displayStyle(size: 22, weight: FontWeight.w800)),
            ),
            _ruota(
              itemCount: 60,
              controller: _minutoCtrl,
              onChanged: (i) => setState(() => _minuto = i),
              etichetta: (i) => i.toString().padLeft(2, '0'),
            ),
          ],
        ),
      );
}
