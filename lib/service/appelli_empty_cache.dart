import 'dart:convert';

import 'package:appuniparthenope/core/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Memoria dei corsi che "oggi non hanno appelli".
///
/// All'avvio venivano interrogati tutti gli insegnamenti del libretto (21
/// nel caso segnalato) e 16 rispondevano 403 — cioe' "nessun appello
/// aperto per questo insegnamento" — ma il tempo lo pagavamo lo stesso
/// (circa 3,7 s). Un insegnamento senza appelli non ne apre uno nel giro
/// di pochi minuti: qui teniamo traccia degli adId gia' risultati vuoti e
/// li saltiamo per [ttl], riducendo drasticamente le richieste in avvio.
///
/// Il salto e' sempre bypassabile: ogni refresh esplicito dell'utente
/// (pull-to-refresh, forceRefresh) interroga di nuovo tutto.
class AppelliEmptyCache {
  AppelliEmptyCache._();

  /// Finestra di validita' del "niente appelli": abbastanza lunga da
  /// coprire l'avvio e la navigazione fra le schermate, abbastanza corta
  /// da non nascondere un appello appena pubblicato.
  static const Duration ttl = Duration(minutes: 45);

  static String _chiave(String userId) => 'appelli_no_sessions_$userId';

  /// Copia in RAM per evitare di rileggere le preferenze a ogni fetch.
  static Map<String, int>? _memoria;
  static String? _utenteInMemoria;

  static Future<Map<String, int>> _leggi(String userId) async {
    if (_memoria != null && _utenteInMemoria == userId) return _memoria!;
    try {
      final prefs = await SharedPreferences.getInstance();
      final grezzo = prefs.getString(_chiave(userId));
      final decodificato = grezzo == null
          ? <String, int>{}
          : (jsonDecode(grezzo) as Map<String, dynamic>).map(
              (k, v) => MapEntry(k, (v as num).toInt()),
            );
      _memoria = decodificato;
      _utenteInMemoria = userId;
      return decodificato;
    } catch (e) {
      AppLogger.warning('APPELLI CACHE lettura fallita', e);
      _memoria = <String, int>{};
      _utenteInMemoria = userId;
      return _memoria!;
    }
  }

  static Future<void> _scrivi(String userId, Map<String, int> dati) async {
    _memoria = dati;
    _utenteInMemoria = userId;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_chiave(userId), jsonEncode(dati));
    } catch (e) {
      AppLogger.warning('APPELLI CACHE scrittura fallita', e);
    }
  }

  /// adId che possiamo saltare perche' risultati senza appelli di recente.
  static Future<Set<int>> adIdsSenzaAppelli(String userId) async {
    final dati = await _leggi(userId);
    if (dati.isEmpty) return <int>{};

    final ora = DateTime.now().millisecondsSinceEpoch;
    final limite = ttl.inMilliseconds;
    final validi = <int>{};
    var scaduti = false;

    dati.forEach((adId, quando) {
      if (ora - quando <= limite) {
        final parsed = int.tryParse(adId);
        if (parsed != null) validi.add(parsed);
      } else {
        scaduti = true;
      }
    });

    if (scaduti) {
      dati.removeWhere((_, quando) => ora - quando > limite);
      await _scrivi(userId, dati);
    }
    return validi;
  }

  /// Aggiorna la memoria dopo una richiesta reale.
  ///
  /// - [senzaAppelli]: adId che hanno risposto "nessun appello" (403).
  /// - [conAppelli]: adId che hanno prodotto appelli o errori veri; questi
  ///   vengono rimossi dalla lista dei saltabili.
  static Future<void> aggiorna({
    required String userId,
    required Iterable<int> senzaAppelli,
    required Iterable<int> conAppelli,
  }) async {
    final dati = Map<String, int>.from(await _leggi(userId));
    final ora = DateTime.now().millisecondsSinceEpoch;

    for (final adId in senzaAppelli) {
      dati['$adId'] = ora;
    }
    for (final adId in conAppelli) {
      dati.remove('$adId');
    }
    await _scrivi(userId, dati);
  }

  /// Svuota la memoria dell'utente (logout, cambio carriera).
  static Future<void> pulisci(String userId) async {
    _memoria = null;
    _utenteInMemoria = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_chiave(userId));
    } catch (_) {}
  }
}
