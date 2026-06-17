import 'dart:convert';

class TotalExamStudent {
  int totAdSuperate;
  int numAdSuperate;
  double cfuPar;
  double cfuTot;

  TotalExamStudent({
    required this.totAdSuperate,
    required this.numAdSuperate,
    required this.cfuPar,
    required this.cfuTot,
  });

  factory TotalExamStudent.fromRawJson(String str) =>
      TotalExamStudent.fromJson(json.decode(str));

  String toRawJson() => json.encode(toJson());

  factory TotalExamStudent.fromJson(Map<String, dynamic> json) =>
      TotalExamStudent(
        totAdSuperate: json["totAdSuperate"],
        numAdSuperate: json["numAdSuperate"],
        cfuPar: json["cfuPar"],
        cfuTot: json["cfuTot"],
      );

  Map<String, dynamic> toJson() => {
        "totAdSuperate": totAdSuperate,
        "numAdSuperate": numAdSuperate,
        "cfuPar": cfuPar,
        "cfuTot": cfuTot,
      };
}

//Average Model
class AverageInfo {
  final double trenta;
  final int baseTrenta;
  final int baseCentodieci;
  final double centodieci;

  AverageInfo({
    required this.trenta,
    required this.baseTrenta,
    required this.baseCentodieci,
    required this.centodieci,
  });

  factory AverageInfo.fromRawJson(String str) =>
      AverageInfo.fromJson(json.decode(str));

  String toRawJson() => json.encode(toJson());

  static double _parseDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    final normalized = value.toString().replaceAll(',', '.').trim();
    return double.tryParse(normalized) ?? 0;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim()) ?? 0;
  }

  factory AverageInfo.fromJson(Map<String, dynamic> json) => AverageInfo(
        trenta: _parseDouble(json["trenta"]),
        baseTrenta: _parseInt(json["base_trenta"]),
        baseCentodieci: _parseInt(json["base_centodieci"]),
        centodieci: _parseDouble(json["centodieci"]),
      );

  Map<String, dynamic> toJson() => {
        "trenta": trenta,
        "base_trenta": baseTrenta,
        "base_centodieci": baseCentodieci,
        "centodieci": centodieci,
      };
}
