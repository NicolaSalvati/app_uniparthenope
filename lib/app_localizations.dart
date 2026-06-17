import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  late Map<String, String> _localizedStrings;

  Future<bool> load() async {
    try {
      final jsonString = await rootBundle
          .loadString('assets/lang/intl_${locale.languageCode}.arb');
      Map<String, dynamic> jsonMap = json.decode(jsonString);
      _localizedStrings = jsonMap.map((key, value) {
        return MapEntry(key, value.toString());
      });
      return true;
    } catch (e) {
      debugPrint('Error loading localization file: $e');
      rethrow;
    }
  }

  String translate(String key, {String? fallback}) {
    final translated = _localizedStrings[key];
    if (translated != null && translated.isNotEmpty) {
      return translated;
    }

    final resolvedFallback = fallback?.trim();
    if (resolvedFallback != null && resolvedFallback.isNotEmpty) {
      debugPrint('Missing localization for key "$key", using fallback.');
      return resolvedFallback;
    }

    debugPrint('Missing localization for key "$key".');
    return _humanizeKey(key);
  }

  String _humanizeKey(String key) {
    final normalized = key
        .replaceAll(RegExp(r'[_\-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (normalized.isEmpty) {
      return key;
    }

    return normalized[0].toUpperCase() + normalized.substring(1);
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'it'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    AppLocalizations localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(LocalizationsDelegate<AppLocalizations> old) => false;
}
