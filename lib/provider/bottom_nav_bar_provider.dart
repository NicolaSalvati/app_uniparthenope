import 'package:flutter/material.dart';

/// Stato condiviso della barra di navigazione inferiore.
/// Conserva l'indice della voce attiva: ogni schermata lo imposta alla
/// propria apertura, cosi' la voce corretta risulta evidenziata anche
/// quando si arriva a una pagina da percorsi diversi dalla barra.
class BottomNavBarProvider with ChangeNotifier {
  /// Valore da usare quando nessuna voce della barra deve risultare attiva
  /// (pagine raggiungibili solo dal menu o da altre schermate).
  static const int none = -1;

  /// 0 = Home, la voce attiva all'avvio dell'app
  int _currentIndex = 0;

  int get currentIndex => _currentIndex;

  void updateIndex(int newIndex) {
    if (newIndex == _currentIndex) return;
    _currentIndex = newIndex;
    notifyListeners();
  }

  /// Riporta la selezione sulla Home (usato al logout)
  void reset() {
    _currentIndex = 0;
    notifyListeners();
  }
}
