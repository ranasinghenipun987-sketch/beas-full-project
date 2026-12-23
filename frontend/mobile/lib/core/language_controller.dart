import 'package:flutter/material.dart';

/// Shared locale state so the donor can switch between English and Sinhala.
class LanguageController {
  static final ValueNotifier<Locale> locale =
      ValueNotifier<Locale>(const Locale('en'));

  static void setLanguage(String languageCode) {
    locale.value = Locale(languageCode);
  }
}
