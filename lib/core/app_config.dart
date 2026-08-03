/// Configurazione centralizzata del backend.
///
/// Finché il gateway v3 è in fase di test, [useV3Gateway] è l'unico
/// interruttore da cambiare per spostare TUTTA l'app da un backend
/// all'altro — prima era duplicato come literal in 6 service file diversi.
class AppConfig {
  AppConfig._();

  /// true  -> api-dev.uniparthenope.it (gateway v3, ambiente di test)
  /// false -> api.uniparthenope.it (sistema v1/v2 legacy, produzione attuale)
  static const bool useV3Gateway =
      bool.fromEnvironment('USE_V3_GATEWAY', defaultValue: true);

  static const String _legacyBaseUrl = 'https://api.uniparthenope.it';
  static const String _v3GatewayBaseUrl = 'https://api-dev.uniparthenope.it';

  static String get baseUrl =>
      useV3Gateway ? _v3GatewayBaseUrl : _legacyBaseUrl;

  /// Base URL del sistema v1/v2, indipendente da [useV3Gateway].
  ///
  /// Da usare per gli endpoint esposti solo dal backend storico, come foto
  /// profilo e QR-Code, anche quando l'app punta al gateway v3.
  static String get legacyBaseUrl => _legacyBaseUrl;

  /// Abilita il recupero degli appelli tramite l'endpoint batch del gateway
  /// v3 (`/v3/exam-sessions`). Interruttore separato da [useV3Gateway]: se
  /// disattivato, gli appelli vengono richiesti un insegnamento alla volta
  /// agli endpoint legacy.
  static const bool useV3ExamSessionsBatch =
      bool.fromEnvironment('USE_V3_EXAM_SESSIONS_BATCH', defaultValue: true);
}
