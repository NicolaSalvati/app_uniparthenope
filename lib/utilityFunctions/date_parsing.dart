/// Parsing unico per tutte le date che arrivano da Esse3 / gateway.
///
/// Esse3 non e' coerente: sullo stesso payload possono comparire
/// `2026-07-19T09:00:00`, `19/07/2026`, `19/07/2026 09:00`, `2026/07/19 09:00`
/// e persino `19-07-26`. Prima ogni layer si scriveva il suo parser (uno con
/// `DateTime.parse`, uno con `DateFormat('yyyy/MM/dd HH:mm')`, uno con lo
/// split su `/`): risultato, ordinamenti inerti ed eccezioni che svuotavano
/// intere schede. Da qui in poi il parser e' uno solo.
DateTime? parseEsse3Date(Object? valore) {
  if (valore == null) return null;
  if (valore is DateTime) return valore;
  final testo = valore.toString().trim();
  if (testo.isEmpty) return null;

  final diretta = DateTime.tryParse(testo);
  if (diretta != null) return diretta;

  final match = RegExp(
    r'^(\d{1,4})[/\-.](\d{1,2})[/\-.](\d{1,4})(?:[ T](\d{1,2}):(\d{2}))?',
  ).firstMatch(testo);
  if (match == null) return null;

  final a = int.tryParse(match.group(1) ?? '');
  final b = int.tryParse(match.group(2) ?? '');
  final c = int.tryParse(match.group(3) ?? '');
  if (a == null || b == null || c == null) return null;

  final ora = int.tryParse(match.group(4) ?? '') ?? 0;
  final minuti = int.tryParse(match.group(5) ?? '') ?? 0;

  // yyyy/MM/dd oppure dd/MM/yyyy.
  if (a > 31) return DateTime(a, b, c, ora, minuti);
  final anno = c < 100 ? 2000 + c : c;
  return DateTime(anno, b, a, ora, minuti);
}

/// Mezzanotte di oggi: soglia usata ovunque per decidere se un appello e'
/// passato (un esame che si tiene oggi NON e' scaduto).
DateTime oggiAMezzanotte() {
  final ora = DateTime.now();
  return DateTime(ora.year, ora.month, ora.day);
}
