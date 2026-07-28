import 'dart:convert';

/// Voce di orario inserita a mano dal docente: non esiste un'API per
/// l'orario delle lezioni (e' variabile di sessione in sessione), quindi il
/// docente se lo compone da solo in base ai propri corsi. Persistita solo
/// sul device, non sul server.
class PersonalScheduleEntry {
  final String id;
  final int weekday; // 1 = lunedì .. 7 = domenica
  final String corso;
  final String aula;
  final int oraInizioMinuti; // minuti dalla mezzanotte
  final int oraFineMinuti;

  const PersonalScheduleEntry({
    required this.id,
    required this.weekday,
    required this.corso,
    required this.aula,
    required this.oraInizioMinuti,
    required this.oraFineMinuti,
  });

  factory PersonalScheduleEntry.fromJson(Map<String, dynamic> json) =>
      PersonalScheduleEntry(
        id: json['id'] as String,
        weekday: json['weekday'] as int,
        corso: json['corso'] as String,
        aula: json['aula'] as String,
        oraInizioMinuti: json['oraInizioMinuti'] as int,
        oraFineMinuti: json['oraFineMinuti'] as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'weekday': weekday,
        'corso': corso,
        'aula': aula,
        'oraInizioMinuti': oraInizioMinuti,
        'oraFineMinuti': oraFineMinuti,
      };

  static List<PersonalScheduleEntry> listFromRawJson(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => PersonalScheduleEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static String listToRawJson(List<PersonalScheduleEntry> voci) =>
      jsonEncode(voci.map((v) => v.toJson()).toList());
}
