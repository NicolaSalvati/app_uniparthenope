import 'package:appuniparthenope/model/teacherService/personal_schedule_entry.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Orario personale del docente: nessuna API lo fornisce (e' variabile ad
/// ogni sessione), quindi il docente se lo costruisce da solo in base ai
/// propri corsi. Persistito solo sul device (SharedPreferences), non
/// sincronizzato col server.
class ProfessorScheduleProvider extends ChangeNotifier {
  static const String _keyPrefix = 'professor_personal_schedule_';

  List<PersonalScheduleEntry> _voci = [];
  bool _caricato = false;

  List<PersonalScheduleEntry> get voci => _voci;
  bool get caricato => _caricato;

  List<PersonalScheduleEntry> perGiorno(int weekday) =>
      _voci.where((v) => v.weekday == weekday).toList()
        ..sort((a, b) => a.oraInizioMinuti.compareTo(b.oraInizioMinuti));

  Future<void> carica(String scopeKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyPrefix$scopeKey');
    _voci = raw == null ? [] : PersonalScheduleEntry.listFromRawJson(raw);
    _caricato = true;
    notifyListeners();
  }

  Future<void> aggiungi(String scopeKey, PersonalScheduleEntry voce) async {
    _voci = [..._voci, voce];
    notifyListeners();
    await _salva(scopeKey);
  }

  Future<void> rimuovi(String scopeKey, String id) async {
    _voci = _voci.where((v) => v.id != id).toList();
    notifyListeners();
    await _salva(scopeKey);
  }

  Future<void> _salva(String scopeKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        '$_keyPrefix$scopeKey', PersonalScheduleEntry.listToRawJson(_voci));
  }
}
