import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../theme.dart';
import '../utils/validators.dart';
import '../widgets/buttons.dart';
import '../widgets/decor.dart';
import '../widgets/form_widgets.dart';
import '../widgets/logo.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _emailError;
  String? _passwordError;
  String? _formError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = S.read(context);
    setState(() {
      _emailError = Validators.email(_email.text, s);
      _passwordError = _password.text.isEmpty ? s.passwordShort : null;
      _formError = null;
    });
    if (_emailError != null || _passwordError != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await context.read<AuthController>().login(_email.text, _password.text);
      // Главный экран откроется сам: корень приложения следит за статусом входа
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        // 401 — «Invalid email or password», 429 — блокировка / лимит: сервер присылает понятный текст
        _formError = e.isNetwork ? s.networkError : e.message(s.unexpectedError);
        _emailError = e.fieldErrors['email'];
        _passwordError = e.fieldErrors['password'];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      extendBodyBehindAppBar: true,
      body: SoftBackground(
        child: SafeArea(
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              children: [
                const Center(child: HealthlyLogo()),
                const SizedBox(height: 28),
                Text(s.loginTitle, style: GoogleFonts.inter(fontSize: 30, fontWeight: FontWeight.w500, height: 1.15)),
                const SizedBox(height: 10),
                Text(s.loginSubtitle,
                    style: GoogleFonts.inter(fontSize: 15, height: 1.5, color: AppColors.textSecondary)),
                const SizedBox(height: 28),
                LabeledField(
                  label: s.email,
                  controller: _email,
                  hint: s.emailPlaceholder,
                  error: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                ),
                const SizedBox(height: 18),
                LabeledField(
                  label: s.password,
                  controller: _password,
                  hint: s.passwordPlaceholder,
                  error: _passwordError,
                  obscure: _obscure,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  suffix: IconButton(
                    tooltip: _obscure ? s.showPassword : s.hidePassword,
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: AppColors.textSecondary),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                const SizedBox(height: 24),
                if (_formError != null) ...[ErrorBanner(_formError!), const SizedBox(height: 16)],
                AppButton(label: s.signIn, loading: _loading, onPressed: _submit),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: Text(s.noAccount, style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary))),
                    const SizedBox(width: 12),
                    AppButton(
                      label: s.createAccount,
                      tone: ButtonTone.soft,
                      arrow: false,
                      expand: false,
                      onPressed: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(builder: (_) => const RegisterScreen())),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                PrivacyTagline(s.privacyTagline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
