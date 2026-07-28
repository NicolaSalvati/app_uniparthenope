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

  /// Interruttore SEPARATO da [useV3Gateway] per il batch nativo degli
  /// appelli. Riattivato il 28/07/2026 dopo diagnosi con account reale: il
  /// gateway funzionava già bene (stesso 403 identico su diretto e proxy
  /// legacy per gli stessi adId — non un bug), i problemi erano un
  /// page_size troppo alto (412, ora corretto lato gateway) e una
  /// classificazione lato app basata sul testo del messaggio invece che
  /// sul codice numerico (vedi _getAppelliStudentV3).
  static const bool useV3ExamSessionsBatch =
      bool.fromEnvironment('USE_V3_EXAM_SESSIONS_BATCH', defaultValue: true);
}
