class LecturesInfo {
  final String nomeLezione;
  final String dataLezione;
  final String orarioLezione;

  LecturesInfo(
      {required this.nomeLezione,
      required this.dataLezione,
      required this.orarioLezione});

  factory LecturesInfo.fromJson(Map<String, dynamic> data) {
    return LecturesInfo(
      nomeLezione: _readString(data, [
        'nomeLezione',
        'nome_lezione',
        'title',
        'name',
      ]),
      dataLezione: _readString(data, [
        'dataLezione',
        'data_lezione',
        'date',
        'giorno',
      ]),
      orarioLezione: _readString(data, [
        'orarioLezione',
        'orario_lezione',
        'time',
        'ora',
      ]),
    );
  }
}

String _readString(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value != null && value.toString().trim().isNotEmpty) {
      return value.toString();
    }
  }
  return '';
}
