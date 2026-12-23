import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/auth_service.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.auth, required this.onSignedIn});

  final AuthService auth;
  final VoidCallback onSignedIn;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _dateOfBirth = TextEditingController(text: '2000-01-01');
  final _lastDonationDate = TextEditingController();
  String _bloodGroup = 'O+';
  bool _hasDonatedBefore = false;
  bool _registering = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    _dateOfBirth.dispose();
    _lastDonationDate.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_registering) {
        final lastDateText = _lastDonationDate.text.trim();
        if (_hasDonatedBefore && lastDateText.isEmpty) {
          setState(() {
            _error = 'Please enter your last donation date (YYYY-MM-DD).';
            _busy = false;
          });
          return;
        }

        final profile = {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'blood_group': _bloodGroup,
          'date_of_birth': _dateOfBirth.text.trim(),
          'has_donated_before': _hasDonatedBefore,
          if (_hasDonatedBefore) 'last_donation_date': lastDateText,
        };
        await widget.auth.signUp(
          _email.text.trim(),
          _password.text,
          name: profile['name'] as String,
        );
        await ApiClient(auth: widget.auth).post('/donor/bootstrap', profile);
      } else {
        await widget.auth.signIn(_email.text.trim(), _password.text);
        final pendingProfile = await widget.auth.getPendingDonor();
        if (pendingProfile != null) {
          await ApiClient(auth: widget.auth).post(
            '/donor/bootstrap',
            pendingProfile,
          );
          await widget.auth.clearPendingDonor();
        }
      }
      widget.onSignedIn();
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.bloodtype, color: Color(0xffb51f36), size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'BEAS Donor',
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const Text(
                      'Sign in to view donation history and emergency alerts',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    _field(_email, 'Email', keyboard: TextInputType.emailAddress),
                    const SizedBox(height: 12),
                    _field(_password, 'Password', obscure: true),
                    if (_registering) ...[
                      const SizedBox(height: 12),
                      _field(_name, 'Full name'),
                      const SizedBox(height: 12),
                      _field(_phone, 'Phone number', keyboard: TextInputType.phone),
                      const SizedBox(height: 12),
                      _field(_dateOfBirth, 'Date of birth (YYYY-MM-DD)'),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _bloodGroup,
                        decoration: const InputDecoration(
                          labelText: 'Blood group',
                          border: OutlineInputBorder(),
                        ),
                        items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                            .map((group) => DropdownMenuItem(
                                  value: group,
                                  child: Text(group),
                                ))
                            .toList(),
                        onChanged: (value) => setState(
                          () => _bloodGroup = value ?? 'O+',
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Have you donated blood before?'),
                        subtitle: const Text(
                          'Required to calculate your next eligible date',
                        ),
                        value: _hasDonatedBefore,
                        onChanged: (value) => setState(() {
                          _hasDonatedBefore = value;
                          if (!value) _lastDonationDate.clear();
                        }),
                      ),
                      if (_hasDonatedBefore) ...[
                        const SizedBox(height: 8),
                        _field(
                          _lastDonationDate,
                          'Last donation date (YYYY-MM-DD)',
                        ),
                      ],
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy
                          ? 'Please wait…'
                          : _registering
                              ? 'Create donor account'
                              : 'Sign in'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _registering = !_registering;
                        _error = null;
                      }),
                      child: Text(_registering
                          ? 'Already registered? Sign in'
                          : 'New donor? Create account'),
                    ),
                    const Text(
                      'Medical eligibility is always confirmed by qualified donation-site staff.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool obscure = false,
    TextInputType? keyboard,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}