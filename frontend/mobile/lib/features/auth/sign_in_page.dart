import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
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
  bool _obscurePassword = true;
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.crimson,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.bloodtype,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'BEAS',
                        style: TextStyle(
                          color: AppColors.navy,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'DONOR APP',
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    _registering ? 'VOLUNTARY BLOOD DONOR' : 'DONOR SIGN IN',
                    style: const TextStyle(
                      color: AppColors.crimson,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _registering ? 'Create your account' : 'Welcome back.',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _registering
                        ? 'Register as a voluntary blood donor to respond to nearby urgent requests.'
                        : 'Sign in to manage your donations and stay ready to respond.',
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_registering) ...[
                    _labeledField(
                      label: 'Full name',
                      controller: _name,
                      hint: 'Enter your full name',
                    ),
                    const SizedBox(height: 14),
                  ],
                  _labeledField(
                    label: 'Email',
                    controller: _email,
                    hint: 'you@example.com',
                    keyboard: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),
                  if (_registering) ...[
                    _labeledField(
                      label: 'Phone',
                      controller: _phone,
                      hint: '+94 7X XXX XXXX',
                      keyboard: TextInputType.phone,
                    ),
                    const SizedBox(height: 14),
                  ],
                  _labeledField(
                    label: 'Password',
                    controller: _password,
                    hint: _registering ? 'Create password' : 'Enter your password',
                    obscure: _obscurePassword,
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.mutedText,
                        size: 20,
                      ),
                    ),
                  ),
                  if (_registering) ...[
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Blood group',
                                style: TextStyle(
                                  color: AppColors.navy,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: _bloodGroup,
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
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _labeledField(
                            label: 'Date of birth',
                            controller: _dateOfBirth,
                            hint: 'YYYY-MM-DD',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.crimson,
                        title: const Text(
                          'Have you donated blood before?',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: const Text(
                          'Required to estimate your next eligible date',
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12,
                          ),
                        ),
                        value: _hasDonatedBefore,
                        onChanged: (value) => setState(() {
                          _hasDonatedBefore = value;
                          if (!value) _lastDonationDate.clear();
                        }),
                      ),
                    ),
                    if (_hasDonatedBefore) ...[
                      const SizedBox(height: 14),
                      _labeledField(
                        label: 'Last donation date',
                        controller: _lastDonationDate,
                        hint: 'YYYY-MM-DD',
                      ),
                    ],
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.crimsonSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFF5C2C7),
                        ),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.crimson,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _busy
                              ? 'Please wait…'
                              : _registering
                                  ? 'Create Account'
                                  : 'Sign In',
                        ),
                        if (!_busy) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 18),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => setState(() {
                      _registering = !_registering;
                      _error = null;
                    }),
                    child: Text(
                      _registering
                          ? 'Already have an account? Sign In'
                          : 'New to BEAS? Create an account',
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.infoSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          color: AppColors.navy,
                          size: 20,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your privacy & safety matter',
                                style: TextStyle(
                                  color: AppColors.navy,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Medical eligibility is always confirmed by qualified donation-site staff.',
                                style: TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _labeledField({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    TextInputType? keyboard,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboard,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}