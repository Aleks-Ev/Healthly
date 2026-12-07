import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../state/locale_controller.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/buttons.dart';
import 'care_screen.dart';
import 'healthly_id_screen.dart';
import 'notifications_screen.dart';

/// Профиль: данные пользователя, язык, выход. Редактирование и смена пароля — следующим шагом.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final auth = context.watch<AuthController>();
    final locale = context.watch<LocaleController>();
    final user = auth.user;

    String orNotSet(String? v) => (v == null || v.isEmpty) ? s.notSet : v;

    return Scaffold(
      appBar: AppBar(title: Text(s.profileTitle)),
      body: user == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.accentGreen))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.bgMint,
                      child: Text(
                        user.fullName.isEmpty ? '?' : user.fullName.characters.first.toUpperCase(),
                        style: AppTheme.serif(28, color: AppColors.bgDark),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.fullName, style: AppTheme.serif(28)),
                          Text(user.email, style: GoogleFonts.inter(fontSize: 13.5, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _Section(children: [
                  if (user.patientCode != null)
                    _Row(
                      label: s.healthlyId,
                      value: user.patientCode!,
                      trailing: const Icon(Icons.qr_code_2, color: AppColors.accentGreen),
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => HealthlyIdScreen(code: user.patientCode!))),
                    ),
                  _Row(label: s.phone, value: orNotSet(user.phoneNumber)),
                  _Row(label: s.dateOfBirth, value: orNotSet(formatIsoDate(user.dateOfBirth))),
                  _Row(label: s.gender, value: orNotSet(s.genders[user.gender] ?? user.gender)),
                  _Row(label: s.cityLabel, value: orNotSet(user.city)),
                  _Row(label: s.height, value: user.height == null ? s.notSet : '${formatNumber(user.height!)} cm'),
                  _Row(label: s.weight, value: user.weight == null ? s.notSet : '${formatNumber(user.weight!)} kg'),
                ]),
                const SizedBox(height: 16),
                _Section(children: [
                  _Row(
                    label: s.careTitle,
                    value: '',
                    trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const CareScreen())),
                  ),
                  _Row(
                    label: s.notificationsTitle,
                    value: '',
                    trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const NotificationsScreen())),
                  ),
                ]),
                const SizedBox(height: 16),
                _Section(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(child: Text(s.language, style: GoogleFonts.inter(fontSize: 14.5))),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'en', label: Text('English')),
                            ButtonSegment(value: 'tr', label: Text('Türkçe')),
                          ],
                          selected: {locale.code},
                          showSelectedIcon: false,
                          onSelectionChanged: (v) => locale.setLanguage(v.first),
                        ),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 28),
                AppButton(
                  label: s.logOut,
                  tone: ButtonTone.soft,
                  arrow: false,
                  onPressed: () => context.read<AuthController>().logout(),
                ),
              ],
            ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderLight),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 16, endIndent: 16),
              children[i],
            ],
          ],
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.trailing, this.onTap});

  final String label;
  final String value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary)),
              ),
              Flexible(
                child: Text(value,
                    textAlign: TextAlign.right,
                    style: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w500)),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      );
}
