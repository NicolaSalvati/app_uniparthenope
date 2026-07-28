// =============================================================================
//  Aggiunta della tessera universitaria al portafoglio digitale del telefono
// =============================================================================
//
//  Questo file contiene TUTTO cio' che serve alla funzione "aggiungi al
//  wallet", per tenere la logica in un unico punto e semplificare la
//  manutenzione futura:
//
//   1. [PortafoglioDigitale]        -> quale wallet e' disponibile sul device
//   2. [ServizioWalletTessera]      -> dialogo con il backend e apertura link
//   3. [BottoneWallet]              -> il bottone "condividi" della tessera
//   4. [_FoglioWallet]              -> il pannello di conferma che compare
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
//  Il backend deve esporre gli endpoint indicati in [ServizioWalletTessera]
//  e rispondere con un JSON del tipo:  { "url": "https://..." }
//  Finche' gli endpoint non esistono, l'app mostra un avviso gentile e non
//  va in errore: nessun'altra parte dell'app viene toccata.
// =============================================================================

import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/logger.dart';
import '../../../provider/auth_provider.dart';

/// Colori della tessera, ripetuti qui per non dipendere da altri file.
abstract class _Colori {
  static const Color blu = Color(0xFF0A4787);
  static const Color oro = Color(0xFFE7AB1B);
  static const Color errore = Color(0xFFB21F1F);
}

/// Portafoglio digitale utilizzabile sul dispositivo corrente.
enum PortafoglioDigitale {
  apple,
  google,

  /// Web o piattaforme desktop: la funzione non ha senso e va nascosta.
  nonSupportato;

  /// Nome da mostrare all'utente.
  String get nome {
    switch (this) {
      case PortafoglioDigitale.apple:
        return 'Apple Wallet';
      case PortafoglioDigitale.google:
        return 'Google Wallet';
      case PortafoglioDigitale.nonSupportato:
        return 'Portafoglio digitale';
    }
  }
}

/// Esito di un tentativo di aggiunta al wallet.
///
/// Si usa una piccola classe invece di lanciare eccezioni: chi chiama deve
/// solo mostrare [messaggio] all'utente, senza try/catch sparsi nella UI.
class EsitoWallet {
  final bool riuscito;
  final String messaggio;

  const EsitoWallet._(this.riuscito, this.messaggio);

  const EsitoWallet.ok(String messaggio) : this._(true, messaggio);

  const EsitoWallet.errore(String messaggio) : this._(false, messaggio);
}

/// Unico punto di contatto con il backend per la tessera nel wallet.
class ServizioWalletTessera {
  ServizioWalletTessera._();

  static const String _baseUrl = 'https://api.uniparthenope.it';

  /// Endpoint da implementare lato server.
  ///
  /// Devono restituire `200` con un JSON `{ "url": "..." }`:
  ///  - Apple:  URL del file `.pkpass` firmato (servito con MIME
  ///            `application/vnd.apple.pkpass`, cosi' iOS apre Wallet);
  ///  - Google: URL `https://pay.google.com/gp/v/save/<jwt>`.
  static const String _percorsoApple = '/Badges/v2/wallet/apple';
  static const String _percorsoGoogle = '/Badges/v2/wallet/google';

  /// Oltre questo tempo si rinuncia, per non lasciare il bottone in
  /// caricamento a tempo indeterminato su reti lente.
  static const Duration _attesaMassima = Duration(seconds: 20);

  /// Portafoglio disponibile in base alla piattaforma.
  ///
  /// Su web non esiste alcun wallet raggiungibile dall'app, quindi il
  /// bottone va nascosto: si controlla `kIsWeb` prima di `Platform`,
  /// perche' `Platform` non e' utilizzabile in ambiente web.
  static PortafoglioDigitale get portafoglioDisponibile {
    if (kIsWeb) return PortafoglioDigitale.nonSupportato;
    if (Platform.isIOS) return PortafoglioDigitale.apple;
    if (Platform.isAndroid) return PortafoglioDigitale.google;
    return PortafoglioDigitale.nonSupportato;
  }

  /// Chiede al backend il link della tessera e lo apre, cosi' il sistema
  /// operativo propone il salvataggio nel wallet.
  ///
  /// Non lancia eccezioni: qualunque problema torna dentro [EsitoWallet].
  static Future<EsitoWallet> aggiungiTessera(BuildContext context) async {
    final portafoglio = portafoglioDisponibile;
    if (portafoglio == PortafoglioDigitale.nonSupportato) {
      return const EsitoWallet.errore(
        'Questo dispositivo non supporta il portafoglio digitale.',
      );
    }

    // Credenziali dell'utente autenticato: sono le stesse usate dagli
    // altri servizi dell'app (autenticazione HTTP Basic).
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final utente = authProvider.authenticatedUser?.user;
    final password = authProvider.password;
    if (utente == null || password == null) {
      return const EsitoWallet.errore(
        'Sessione scaduta: accedi di nuovo per aggiungere la tessera.',
      );
    }

    final percorso = portafoglio == PortafoglioDigitale.apple
        ? _percorsoApple
        : _percorsoGoogle;

    try {
      final risposta = await http
          .get(
            Uri.parse('$_baseUrl$percorso'),
            headers: {
              'Authorization': 'Basic '
                  '${base64Encode(utf8.encode('${utente.userId}:$password'))}',
              'Accept': 'application/json',
            },
          )
          .timeout(_attesaMassima);

      // 404 / 501: endpoint non ancora attivo sul server. Non e' un errore
      // dell'utente, quindi si spiega la situazione senza allarmare.
      if (risposta.statusCode == 404 || risposta.statusCode == 501) {
        AppLogger.warning(
          'WALLET endpoint non disponibile ($percorso -> ${risposta.statusCode})',
        );
        return EsitoWallet.errore(
          'La tessera per ${portafoglio.nome} non è ancora disponibile. '
          'Riprova più avanti.',
        );
      }

      if (risposta.statusCode != 200) {
        AppLogger.error('WALLET risposta ${risposta.statusCode} da $percorso');
        return const EsitoWallet.errore(
          'Non è stato possibile preparare la tessera. Riprova.',
        );
      }

      final link = _leggiLink(risposta.body);
      if (link == null) {
        AppLogger.error('WALLET risposta senza link utilizzabile');
        return const EsitoWallet.errore(
          'Risposta del server non valida. Riprova più tardi.',
        );
      }

      // `externalApplication` e' indispensabile: il link deve uscire
      // dall'app, altrimenti iOS/Android non passano la mano al wallet.
      final aperto = await launchUrl(
        link,
        mode: LaunchMode.externalApplication,
      );
      if (!aperto) {
        return EsitoWallet.errore(
          'Impossibile aprire ${portafoglio.nome} su questo dispositivo.',
        );
      }

      AppLogger.info('WALLET tessera inviata a ${portafoglio.nome}');
      return EsitoWallet.ok('Tessera inviata a ${portafoglio.nome}.');
    } catch (errore, traccia) {
      AppLogger.error('WALLET errore durante l\'aggiunta', errore, traccia);
      return const EsitoWallet.errore(
        'Connessione non disponibile: controlla la rete e riprova.',
      );
    }
  }

  /// Estrae il link dal corpo della risposta.
  ///
  /// Si accettano piu' nomi di campo (`url`, `saveUrl`, `passUrl`) per non
  /// dover ritoccare l'app se il backend usa una dicitura diversa.
  static Uri? _leggiLink(String corpo) {
    try {
      final dati = jsonDecode(corpo);
      if (dati is! Map<String, dynamic>) return null;

      for (final campo in ['url', 'saveUrl', 'passUrl']) {
        final valore = dati[campo]?.toString().trim();
        if (valore != null && valore.isNotEmpty) {
          return Uri.tryParse(valore);
        }
      }
    } catch (_) {
      // Corpo non JSON: gestito come risposta non valida da chi chiama.
    }
    return null;
  }
}

/// Bottone "condividi" della tessera, da posizionare in alto a destra.
///
/// Si nasconde da solo (widget vuoto) quando la piattaforma non ha un
/// portafoglio digitale, cosi' la pagina che lo usa non deve fare
/// controlli.
class BottoneWallet extends StatefulWidget {
  const BottoneWallet({super.key});

  @override
  State<BottoneWallet> createState() => _BottoneWalletState();
}

class _BottoneWalletState extends State<BottoneWallet> {
  /// Vero mentre si attende il link dal backend: evita doppi tocchi.
  bool _inCorso = false;

  @override
  Widget build(BuildContext context) {
    final portafoglio = ServizioWalletTessera.portafoglioDisponibile;
    if (portafoglio == PortafoglioDigitale.nonSupportato) {
      return const SizedBox.shrink();
    }

    return IconButton(
      tooltip: 'Aggiungi a ${portafoglio.nome}',
      onPressed: _inCorso ? null : () => _apriFoglio(portafoglio),
      icon: _inCorso
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.4,
              ),
            )
          : const Icon(
              Icons.ios_share_rounded,
              color: Colors.white,
              size: 24,
            ),
    );
  }

  /// Mostra il pannello di conferma e, se l'utente accetta, avvia
  /// l'aggiunta al wallet.
  Future<void> _apriFoglio(PortafoglioDigitale portafoglio) async {
    final confermato = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _FoglioWallet(portafoglio: portafoglio),
    );
    if (confermato != true || !mounted) return;

    setState(() => _inCorso = true);
    final esito = await ServizioWalletTessera.aggiungiTessera(context);
    if (!mounted) return;
    setState(() => _inCorso = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(esito.messaggio),
        backgroundColor: esito.riuscito ? _Colori.blu : _Colori.errore,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Pannello che spiega in una riga cosa succede e chiede conferma.
class _FoglioWallet extends StatelessWidget {
  final PortafoglioDigitale portafoglio;

  const _FoglioWallet({required this.portafoglio});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: _Colori.blu,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Aggiungi a ${portafoglio.nome}',
                    style: const TextStyle(
                      color: _Colori.blu,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'La tessera universitaria viene salvata nel portafoglio del '
              'telefono, con i tuoi dati e il codice QR sempre a portata '
              'di mano, anche senza connessione.',
              style: TextStyle(
                color: Color(0xFF667085),
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _Colori.blu,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  'Continua',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(
                  'Annulla',
                  style: TextStyle(
                    color: _Colori.oro,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
