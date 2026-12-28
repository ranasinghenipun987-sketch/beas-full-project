import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:beas_mobile/l10n/app_localizations.dart';

import 'core/api_client.dart';
import 'core/app_theme.dart';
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
        theme: AppTheme.lightTheme,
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
      return Scaffold(
        backgroundColor: AppColors.crimson,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.bloodtype,
                  color: AppColors.crimson,
                  size: 46,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'BEAS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'BLOOD EMERGENCY ALERT SYSTEM',
                style: TextStyle(
                  color: Color(0xFFFFD6D9),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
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