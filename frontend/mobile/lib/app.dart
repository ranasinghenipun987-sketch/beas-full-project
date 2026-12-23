import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:beas_mobile/l10n/app_localizations.dart';

import 'core/api_client.dart';
import 'core/auth_service.dart';
import 'core/language_controller.dart';
import 'features/auth/sign_in_page.dart';
import 'features/home/donor_home.dart';

class BeasDonorApp extends StatelessWidget {
  const BeasDonorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageController.locale,
      builder: (context, locale, _) => MaterialApp(
      title: 'BEAS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xffb51f36)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xfff6f7f9),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xff1d2939),
        ),
      ),
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('si')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AppGate(),
    ),
    );
  }
}

/// Validates the saved session before opening the donor workspace.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  final AuthService _auth = AuthService();
  late final ApiClient _api = ApiClient(auth: _auth);
  bool _checking = true;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    var valid = await _auth.token != null;
    if (valid) {
      try {
        await _api.get('/me');
      } catch (_) {
        await _auth.signOut();
        valid = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _signedIn = valid;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_signedIn) {
      return DonorHome(
        auth: _auth,
        api: _api,
        onSignOut: () => setState(() => _signedIn = false),
      );
    }
    return SignInPage(
      auth: _auth,
      onSignedIn: () => setState(() => _signedIn = true),
    );
  }
}
