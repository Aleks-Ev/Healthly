import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import '../widgets/buttons.dart';
import '../widgets/decor.dart';
import '../widgets/form_widgets.dart';
import '../widgets/logo.dart';
import 'login_screen.dart';

/// Города сдачи анализов — HealthlyApi/Models/RegistrationOptions.cs (TestingCities).
const testingCities = ['Istanbul', 'Ankara', 'Izmir', 'Antalya', 'Bursa', 'Adana', 'Gaziantep', 'Konya'];
const genderValues = ['Female', 'Male', 'Other'];

/// Регистрация в два шага. Шаг 1 — как в макете (имя, email, пароль),
/// шаг 2 — остальные поля, которые требует API: телефон, дата рождения, пол, город и согласия.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _step = 1;
  bool _loading = false;

  // шаг 1
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  // шаг 2
  final _phone = TextEditingController(); // 10 цифр без +90
  final _accessCode = TextEditingController();
  DateTime? _dateOfBirth;
  String? _gender;
  String? _city;
  bool _showAccessCode = false;
  bool _marketing = false;
  bool _acceptTerms = false;
  bool _acceptMedical = false;

  // ошибки: ключи — имена полей API в нижнем регистре
  Map<String, String> _errors = {};
  String? _formError;

  static const _step1Fields = {'firstname', 'lastname', 'email', 'password'};

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _email, _password, _phone, _accessCode]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _validateStep1(S s) => {
        if (Validators.required(_firstName.text, s.firstNameRequired) case final e?) 'firstname': e,
        if (Validators.required(_lastName.text, s.lastNameRequired) case final e?) 'lastname': e,
        if (Validators.email(_email.text, s) case final e?) 'email': e,
        if (Validators.newPassword(_password.text, s) case final e?) 'password': e,
      };

  Map<String, String> _validateStep2(S s) => {
        if (Validators.phoneDigits(_phone.text, s) case final e?) 'phonenumber': e,
        if (Validators.dateOfBirth(_dateOfBirth, s) case final e?) 'dateofbirth': e,
        if (_gender == null) 'gender': s.genderRequired,
        if (_city == null) 'city': s.cityRequired,
        if (!_acceptTerms) 'acceptterms': s.consentRequired,
        if (!_acceptMedical) 'acceptmedicalauthorization': s.consentRequired,
      };

  void _next() {
    final s = S.read(context);
    final errors = _validateStep1(s);
    setState(() {
      _errors = errors;
      _formError = null;
      if (errors.isEmpty) _step = 2;
    });
    if (errors.isEmpty) FocusScope.of(context).unfocus();
  }

  Future<void> _submit() async {
    final s = S.read(context);
    final errors = _validateStep2(s);
    setState(() {
      _errors = errors;
      _formError = errors.isEmpty ? null : s.fixFields;
    });
    if (errors.isNotEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await context.read<AuthController>().register(RegisterRequest(
            email: _email.text.trim(),
            password: _password.text,
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            phoneNumber: '+90${_phone.text}',
            dateOfBirth: _dateOfBirth!,
            gender: _gender!,
            city: _city!,
            accessCode: _showAccessCode ? _accessCode.text.trim() : null,
            marketingOptIn: _marketing,
            acceptTerms: _acceptTerms,
            acceptMedicalAuthorization: _acceptMedical,
          ));
      // Пользователь сразу вошёл — корень приложения откроет главный экран
    } on ApiException catch (e) {
      if (!mounted) return;
      final fieldErrors = Map<String, String>.from(e.fieldErrors);
      if (e.statusCode == 409) fieldErrors['email'] = e.detail ?? s.emailInvalid; // email уже занят
      setState(() {
        _errors = fieldErrors;
        _formError = e.isNetwork
            ? s.networkError
            : (fieldErrors.isNotEmpty ? s.fixFields : e.message(s.unexpectedError));
        // Ошибка в поле первого шага — возвращаемся туда, чтобы её было видно
        if (fieldErrors.keys.any(_step1Fields.contains)) _step = 1;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 30, 1, 1),
      firstDate: DateTime(now.year - 120),
      lastDate: now,
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked != null) {
      setState(() {
        _dateOfBirth = picked;
        _errors.remove('dateofbirth');
      });
    }
  }

  Future<void> _pickCity() async {
    final s = S.read(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.bgPrimary,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(s.city, style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w600)),
            ),
            for (final city in testingCities)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(city, style: GoogleFonts.inter(fontSize: 15)),
                trailing: city == _city ? const Icon(Icons.check, color: AppColors.accentGreen) : null,
                onTap: () => Navigator.of(context).pop(city),
              ),
            const SizedBox(height: 8),
          ],
          ),
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _city = picked;
        _errors.remove('city');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PopScope(
      canPop: _step == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 1);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(s.stepOf(_step, 2),
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
          centerTitle: true,
        ),
        extendBodyBehindAppBar: true,
        body: SoftBackground(
          child: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _step == 1 ? _buildStep1(s) : _buildStep2(s),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(S s) {
    return AutofillGroup(
      key: const ValueKey('step1'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          const Center(child: HealthlyLogo()),
          const SizedBox(height: 28),
          Text(s.registerTitle, style: GoogleFonts.inter(fontSize: 30, fontWeight: FontWeight.w500, height: 1.15)),
          const SizedBox(height: 10),
          Text(s.registerSubtitle, style: GoogleFonts.inter(fontSize: 15, height: 1.5, color: AppColors.textSecondary)),
          const SizedBox(height: 28),
          LabeledField(
            label: s.firstName,
            controller: _firstName,
            hint: s.namePlaceholder,
            error: _errors['firstname'],
            autofillHints: const [AutofillHints.givenName],
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
          ),
          const SizedBox(height: 18),
          LabeledField(
            label: s.lastName,
            controller: _lastName,
            hint: s.namePlaceholder,
            error: _errors['lastname'],
            autofillHints: const [AutofillHints.familyName],
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
          ),
          const SizedBox(height: 18),
          LabeledField(
            label: s.email,
            controller: _email,
            hint: s.emailPlaceholder,
            error: _errors['email'],
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            maxLength: 256,
          ),
          const SizedBox(height: 18),
          LabeledField(
            label: s.password,
            controller: _password,
            hint: s.newPasswordPlaceholder,
            helper: s.passwordHint,
            error: _errors['password'],
            obscure: _obscure,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _next(),
            maxLength: 128,
            suffix: IconButton(
              tooltip: _obscure ? s.showPassword : s.hidePassword,
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          const SizedBox(height: 28),
          if (_formError != null) ...[ErrorBanner(_formError!), const SizedBox(height: 16)],
          AppButton(label: s.continueLabel, onPressed: _next),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: Text(s.haveAccount, style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary))),
              const SizedBox(width: 12),
              AppButton(
                label: s.signIn,
                tone: ButtonTone.soft,
                arrow: false,
                expand: false,
                onPressed: () => Navigator.of(context)
                    .pushReplacement(MaterialPageRoute<void>(builder: (_) => const LoginScreen())),
              ),
            ],
          ),
          const SizedBox(height: 28),
          PrivacyTagline(s.privacyTagline),
        ],
      ),
    );
  }

  Widget _buildStep2(S s) {
    return ListView(
      key: const ValueKey('step2'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Text(s.detailsTitle, style: AppTheme.serif(34)),
        const SizedBox(height: 10),
        Text(s.detailsText, style: GoogleFonts.inter(fontSize: 15, height: 1.5, color: AppColors.textSecondary)),
        const SizedBox(height: 28),
        LabeledField(
          label: s.phone,
          controller: _phone,
          hint: '5XX XXX XX XX',
          error: _errors['phonenumber'],
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 10,
          onChanged: (_) {
            if (_errors.containsKey('phonenumber')) setState(() => _errors.remove('phonenumber'));
          },
          prefix: Padding(
            padding: const EdgeInsets.only(left: 16, right: 8),
            child: Text('🇹🇷 +90', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500)),
          ),
        ),
        const SizedBox(height: 18),
        PickerField(
          label: s.dateOfBirth,
          value: _dateOfBirth == null ? null : formatDate(_dateOfBirth!),
          placeholder: s.dateOfBirthPlaceholder,
          error: _errors['dateofbirth'],
          icon: Icons.calendar_today_outlined,
          onTap: _pickDate,
        ),
        const SizedBox(height: 18),
        FieldLabel(s.gender),
        Wrap(
          spacing: 10,
          children: [
            for (final g in genderValues)
              ChoiceChip(
                label: Text(s.genders[g] ?? g),
                selected: _gender == g,
                showCheckmark: false,
                labelStyle: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _gender == g ? AppColors.accentMintText : AppColors.textPrimary,
                ),
                backgroundColor: AppColors.bgCard,
                selectedColor: AppColors.accentMint,
                side: BorderSide(color: _gender == g ? AppColors.accentGreen : AppColors.borderLight),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onSelected: (_) => setState(() {
                  _gender = g;
                  _errors.remove('gender');
                }),
              ),
          ],
        ),
        if (_errors['gender'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(_errors['gender']!, style: GoogleFonts.inter(fontSize: 12, color: AppColors.critical)),
          ),
        const SizedBox(height: 18),
        PickerField(
          label: s.city,
          value: _city,
          placeholder: s.cityPlaceholder,
          error: _errors['city'],
          onTap: _pickCity,
        ),
        const SizedBox(height: 14),
        if (!_showAccessCode)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _showAccessCode = true),
              style: TextButton.styleFrom(foregroundColor: AppColors.accentGreen, padding: EdgeInsets.zero),
              child: Text(s.accessCode,
                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, decoration: TextDecoration.underline)),
            ),
          )
        else
          LabeledField(
            label: s.accessCodeLabel,
            controller: _accessCode,
            error: _errors['accesscode'],
            maxLength: 50,
          ),
        const SizedBox(height: 18),
        ConsentTile(
          value: _acceptTerms,
          text: s.termsConsent,
          error: _errors['acceptterms'],
          onChanged: (v) => setState(() {
            _acceptTerms = v;
            _errors.remove('acceptterms');
          }),
        ),
        ConsentTile(
          value: _acceptMedical,
          text: s.medicalConsent,
          error: _errors['acceptmedicalauthorization'],
          onChanged: (v) => setState(() {
            _acceptMedical = v;
            _errors.remove('acceptmedicalauthorization');
          }),
        ),
        ConsentTile(
          value: _marketing,
          text: s.marketing,
          onChanged: (v) => setState(() => _marketing = v),
        ),
        const SizedBox(height: 24),
        if (_formError != null) ...[ErrorBanner(_formError!), const SizedBox(height: 16)],
        AppButton(label: s.createAccount, loading: _loading, onPressed: _submit),
        const SizedBox(height: 16),
        Text(s.termsNote,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        PrivacyTagline(s.privacyTagline),
      ],
    );
  }
}
