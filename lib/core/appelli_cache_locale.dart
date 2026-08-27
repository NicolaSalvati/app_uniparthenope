import 'dart:convert';

import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/model/studentService/check_appello_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Copia su disco dell'ultimo elenco appelli scaricato dal gateway.
///
/// Serve a non far mai aspettare lo studente: al riavvio dell'app la bacheca
/// si disegna subito con questa copia, mentre la richiesta vera viaggia in
/// sottofondo e la sostituisce appena arriva.
///
/// La copia e' separata per utente e per carriera, cosi' chi ha piu' di una
/// carriera non vede i dati dell'altra. Oltre [validita] viene considerata
/// troppo vecchia da mostrare e ignorata.
class AppelliCacheLocale {
  AppelliCacheLocale._();

  static const String _prefissoChiave = 'appelli_studente_';

  /// Oltre questa eta' la copia salvata non viene piu' mostrata.
  static const Duration validita = Duration(hours: 12);

  static String _chiave(String userId, int cdsId) =>
      '$_prefissoChiave${userId}_$cdsId';

  /// Salva l'elenco appena scaricato, sovrascrivendo la copia precedente.
  ///
  /// Un errore di scrittura non viene propagato: la copia locale e' un
  /// vantaggio, non un requisito, e non deve far fallire il caricamento.
  static Future<void> salva({
    required String userId,
    required int cdsId,
    required List<CheckAppello> appelli,
  }) async {
    try {
      final preferenze = await SharedPreferences.getInstance();
      final contenuto = jsonEncode({
        'salvatoIl': DateTime.now().toIso8601String(),
        'appelli': appelli.map((appello) => appello.toJson()).toList(),
      });
      await preferenze.setString(_chiave(userId, cdsId), contenuto);
    } catch (errore) {
      AppLogger.warning('Copia locale appelli non salvata: $errore');
    }
  }

  /// Rilegge l'ultimo elenco salvato per questa carriera.
  ///
  /// Restituisce null quando la copia non esiste, e' piu' vecchia di
  /// [validita] oppure non e' rileggibile.
  static Future<List<CheckAppello>?> leggi({
    required String userId,
    required int cdsId,
  }) async {
    try {
      final preferenze = await SharedPreferences.getInstance();
      final contenuto = preferenze.getString(_chiave(userId, cdsId));
      if (contenuto == null) return null;

      final mappa = jsonDecode(contenuto) as Map<String, dynamic>;
      final salvatoIl = DateTime.tryParse(mappa['salvatoIl']?.toString() ?? '');
      if (salvatoIl == null || DateTime.now().difference(salvatoIl) > validita) {
        return null;
      }

      final voci = mappa['appelli'] as List<dynamic>? ?? const <dynamic>[];
      return voci
          .whereType<Map<String, dynamic>>()
          .map((voce) => CheckAppello.fromJson(voce))
          .toList();
    } catch (errore) {
      AppLogger.warning('Copia locale appelli non rileggibile: $errore');
      return null;
    }
  }

  /// Cancella la copia salvata, ad esempio al logout.
  static Future<void> svuota({
    required String userId,
    required int cdsId,
  }) async {
    try {
      final preferenze = await SharedPreferences.getInstance();
      await preferenze.remove(_chiave(userId, cdsId));
    } catch (errore) {
      AppLogger.warning('Copia locale appelli non cancellata: $errore');
    }
  }
}
