// =============================================================================
//  Aggiunta della tessera universitaria al portafoglio digitale del telefono
// =============================================================================
//
//  Portato dal branch di redesign di un contributore (repo locale
//  app_uniparthenope, non su git — lib/widget/ServicesWidget/
//  PersonalCardWidget/tessera_wallet.dart). Qui si tiene solo la parte di
//  servizio (nessuna dipendenza da widget/UI): la UI del bottone Wallet
//  viene ricostruita nello stile del redesign 2026 quando si implementa
//  la schermata Tessera.
//
//  COME FUNZIONA (importante per chi mette mano al codice)
//  --------------------------------------------------------
//  Una tessera del portafoglio digitale NON puo' essere creata sul
//  telefono: deve essere firmata con i certificati dell'Ateneo, che per
//  ovvie ragioni di sicurezza stanno solo sul server.
//
//   - Apple Wallet  -> serve un file .pkpass firmato con il certificato
//                      "Pass Type ID" dell'Ateneo.
//   - Google Wallet -> serve un link https://pay.google.com/gp/v/save/<jwt>
//                      dove il JWT e' firmato con la chiave dell'issuer.
//
//  Percio' l'app fa solo due cose, semplici e prive di segreti:
//   a) chiede al backend il link della tessera per la piattaforma in uso;
//   b) apre quel link con il browser di sistema, che passa la mano a
//      Apple Wallet o a Google Wallet.
//
//  Il backend deve esporre gli endpoint indicati in [WalletCardService]
//  e rispondere con un JSON del tipo:  { "url": "https://..." }
//  Finche' gli endpoint non esistono, l'app mostra un avviso gentile e non
//  va in errore: nessun'altra parte dell'app viene toccata.
// =============================================================================

import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../core/logger.dart';
import '../provider/auth_provider.dart';

/// Portafoglio digitale utilizzabile sul dispositivo corrente.
enum DigitalWallet {
  apple,
  google,

  /// Web o piattaforme desktop: la funzione non ha senso e va nascosta.
  unsupported;

  /// Nome da mostrare all'utente.
  String get label {
    switch (this) {
      case DigitalWallet.apple:
        return 'Apple Wallet';
      case DigitalWallet.google:
        return 'Google Wallet';
      case DigitalWallet.unsupported:
        return 'Portafoglio digitale';
    }
  }
}

/// Esito di un tentativo di aggiunta al wallet.
///
/// Si usa una piccola classe invece di lanciare eccezioni: chi chiama deve
/// solo mostrare [message] all'utente, senza try/catch sparsi nella UI.
class WalletOutcome {
  final bool success;
  final String message;

  const WalletOutcome._(this.success, this.message);

  const WalletOutcome.ok(String message) : this._(true, message);

  const WalletOutcome.error(String message) : this._(false, message);
}

/// Unico punto di contatto con il backend per la tessera nel wallet.
class WalletCardService {
  WalletCardService._();

  static const String _baseUrl = 'https://api.uniparthenope.it';

  /// Endpoint da implementare lato server.
  ///
  /// Devono restituire `200` con un JSON `{ "url": "..." }`:
  ///  - Apple:  URL del file `.pkpass` firmato (servito con MIME
  ///            `application/vnd.apple.pkpass`, cosi' iOS apre Wallet);
  ///  - Google: URL `https://pay.google.com/gp/v/save/<jwt>`.
  static const String _applePath = '/Badges/v2/wallet/apple';
  static const String _googlePath = '/Badges/v2/wallet/google';

  /// Oltre questo tempo si rinuncia, per non lasciare il bottone in
  /// caricamento a tempo indeterminato su reti lente.
  static const Duration _timeout = Duration(seconds: 20);

  /// Portafoglio disponibile in base alla piattaforma.
  ///
  /// Su web non esiste alcun wallet raggiungibile dall'app, quindi il
  /// bottone va nascosto: si controlla `kIsWeb` prima di `Platform`,
  /// perche' `Platform` non e' utilizzabile in ambiente web.
  static DigitalWallet get availableWallet {
    if (kIsWeb) return DigitalWallet.unsupported;
    if (Platform.isIOS) return DigitalWallet.apple;
    if (Platform.isAndroid) return DigitalWallet.google;
    return DigitalWallet.unsupported;
  }

  /// Chiede al backend il link della tessera per il wallet della
  /// piattaforma corrente. Non lancia eccezioni: qualunque problema
  /// torna dentro [WalletOutcome]. Il chiamante apre poi il link con
  /// `launchUrl(..., mode: LaunchMode.externalApplication)`.
  static Future<({WalletOutcome outcome, Uri? link})> requestCardLink(
      BuildContext context) async {
    final wallet = availableWallet;
    if (wallet == DigitalWallet.unsupported) {
      return (
        outcome: const WalletOutcome.error(
            'Questo dispositivo non supporta il portafoglio digitale.'),
        link: null,
      );
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.authenticatedUser?.user;
    final password = authProvider.password;
    if (user == null || password == null) {
      return (
        outcome: const WalletOutcome.error(
            'Sessione scaduta: accedi di nuovo per aggiungere la tessera.'),
        link: null,
      );
    }

    final path =
        wallet == DigitalWallet.apple ? _applePath : _googlePath;

    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl$path'),
            headers: {
              'Authorization': 'Basic '
                  '${base64Encode(utf8.encode('${user.userId}:$password'))}',
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);

      // 404 / 501: endpoint non ancora attivo sul server. Non e' un errore
      // dell'utente, quindi si spiega la situazione senza allarmare.
      if (response.statusCode == 404 || response.statusCode == 501) {
        AppLogger.warning(
          'WALLET endpoint non disponibile ($path -> ${response.statusCode})',
        );
        return (
          outcome: WalletOutcome.error(
              'La tessera per ${wallet.label} non è ancora disponibile. '
              'Riprova più avanti.'),
          link: null,
        );
      }

      if (response.statusCode != 200) {
        AppLogger.error('WALLET risposta ${response.statusCode} da $path');
        return (
          outcome: const WalletOutcome.error(
              'Non è stato possibile preparare la tessera. Riprova.'),
          link: null,
        );
      }

      final link = _readLink(response.body);
      if (link == null) {
        AppLogger.error('WALLET risposta senza link utilizzabile');
        return (
          outcome: const WalletOutcome.error(
              'Risposta del server non valida. Riprova più tardi.'),
          link: null,
        );
      }

      return (
        outcome: WalletOutcome.ok('Tessera pronta per ${wallet.label}.'),
        link: link,
      );
    } catch (error, stack) {
      AppLogger.error('WALLET errore durante l\'aggiunta', error, stack);
      return (
        outcome: const WalletOutcome.error(
            'Connessione non disponibile: controlla la rete e riprova.'),
        link: null,
      );
    }
  }

  /// Estrae il link dal corpo della risposta.
  ///
  /// Si accettano piu' nomi di campo (`url`, `saveUrl`, `passUrl`) per non
  /// dover ritoccare l'app se il backend usa una dicitura diversa.
  static Uri? _readLink(String body) {
    try {
      final data = jsonDecode(body);
      if (data is! Map<String, dynamic>) return null;

      for (final field in ['url', 'saveUrl', 'passUrl']) {
        final value = data[field]?.toString().trim();
        if (value != null && value.isNotEmpty) {
          return Uri.tryParse(value);
        }
      }
    } catch (_) {
      // Corpo non JSON: gestito come risposta non valida da chi chiama.
    }
    return null;
  }
}
