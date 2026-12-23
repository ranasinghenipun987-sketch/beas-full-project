// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BEAS Donor';

  @override
  String get homeTab => 'Home';

  @override
  String get mapTab => 'Nearby';

  @override
  String get alertsTab => 'Alerts';

  @override
  String get profileTab => 'Profile';

  @override
  String get eligibilityDisclaimer =>
      'Interval-based estimate only. Medical fitness is decided at the donation site.';
}
