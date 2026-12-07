import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/buttons.dart';
import '../widgets/form_widgets.dart';
import 'register_screen.dart' show testingCities;

/// «Your care team»: пациент выбирает врача и лабораторию в своём городе.
/// Запрос → врач/лаборатория принимает → пациент подтверждает доступ (MOBILE_HANDOFF.md, Care team).
class CareScreen extends StatefulWidget {
  const CareScreen({super.key});

  @override
  State<CareScreen> createState() => _CareScreenState();
}

class _CareScreenState extends State<CareScreen> {
  late final ApiClient _api = context.read<ApiClient>();

  List<CareConnection>? _connections;
  CareSuggestions? _suggestions;
  String? _city; // null — город из профиля
  ApiException? _error;
  bool _loadingSuggestions = false;
  bool _showLabs = false;
  final Set<int> _busy = {}; // id связей, по которым идёт запрос

  @override
  void initState() {
    super.initState();
    _city = context.read<AuthController>().user?.city;
    if (_city != null && _city!.isEmpty) _city = null;
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final results = await Future.wait([
        _api.careConnections(),
        _api.careSuggestions(city: _city),
      ]);
      if (!mounted) return;
      setState(() {
        _connections = results[0] as List<CareConnection>;
        _suggestions = results[1] as CareSuggestions;
        _city = _suggestions!.city.isEmpty ? _city : _suggestions!.city;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _changeCity() async {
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
                child: Text(s.cityLabel, style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w600)),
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
    if (picked == null || picked == _city) return;
    setState(() {
      _city = picked;
      _loadingSuggestions = true;
    });
    try {
      final suggestions = await _api.careSuggestions(city: picked);
      if (mounted) setState(() => _suggestions = suggestions);
    } on ApiException catch (e) {
      if (mounted) _snack(_errorText(e));
    } finally {
      if (mounted) setState(() => _loadingSuggestions = false);
    }
  }

  // ---------- действия ----------

  Future<void> _request({DoctorSuggestion? doctor, LaboratorySuggestion? lab}) async {
    final s = S.read(context);
    final name = doctor?.fullName ?? lab!.name;
    final message = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.bgPrimary,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _RequestSheet(name: name, isDoctor: doctor != null),
    );
    if (message == null) return; // закрыли без отправки
    try {
      await _api.requestCare(doctorId: doctor?.id, laboratoryId: lab?.id, message: message);
      _snack(s.requestSent(name));
      await _reloadConnections();
    } on ApiException catch (e) {
      _snack(_errorText(e)); // 409 — уже есть запрос, сервер объясняет
    }
  }

  Future<void> _confirm(CareConnection c) => _act(c, () => _api.confirmCare(c.id));

  Future<void> _end(CareConnection c, {bool ask = false}) async {
    if (ask) {
      final s = S.read(context);
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.bgPrimary,
          title: Text(s.stopTitle, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 18)),
          content: Text(c.isDoctor ? s.stopDoctorText(c.provider.name) : s.stopLabText(c.provider.name),
              style: GoogleFonts.inter(fontSize: 14, height: 1.5)),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s.cancel)),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(s.stopSharing, style: const TextStyle(color: AppColors.critical)),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _act(c, () => _api.endCare(c.id));
  }

  Future<void> _act(CareConnection c, Future<CareConnection> Function() call) async {
    setState(() => _busy.add(c.id));
    try {
      await call();
      await _reloadConnections();
    } on ApiException catch (e) {
      _snack(_errorText(e));
    } finally {
      if (mounted) setState(() => _busy.remove(c.id));
    }
  }

  Future<void> _reloadConnections() async {
    try {
      final connections = await _api.careConnections();
      if (mounted) setState(() => _connections = connections);
    } on ApiException catch (_) {}
  }

  String _errorText(ApiException e) {
    final s = S.read(context);
    return e.isNetwork ? s.networkError : e.message(s.unexpectedError);
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------- экран ----------

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final connections = _connections;
    final suggestions = _suggestions;

    Widget body;
    if (connections == null && _error == null) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
    } else if (connections == null || suggestions == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorText(_error!),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              AppButton(label: s.retry, arrow: false, expand: false, onPressed: _load),
            ],
          ),
        ),
      );
    } else {
      final waiting = connections.where((c) => c.status == CareStatus.accepted).toList();
      final active = connections.where((c) => c.status == CareStatus.active).toList();
      final pending = connections.where((c) => c.status == CareStatus.requested).toList();
      final closed = connections.where((c) => !c.isOpen).toList();
      // С кем уже есть открытая связь — тому повторный запрос не предлагаем
      bool hasOpen(bool doctor, int id) =>
          connections.any((c) => c.isOpen && c.isDoctor == doctor && c.provider.id == id);

      body = RefreshIndicator(
        color: AppColors.accentGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            Text(s.careSubtitle, style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
            const SizedBox(height: 18),

            // 1. Ждут решения пациента
            for (final c in waiting) ...[
              _DecisionCard(
                connection: c,
                busy: _busy.contains(c.id),
                onConfirm: () => _confirm(c),
                onRefuse: () => _end(c),
              ),
              const SizedBox(height: 12),
            ],

            // 2. Текущие врачи и лаборатории
            _Eyebrow(s.careCurrent),
            if (active.isEmpty)
              _Hint(s.careCurrentEmpty)
            else
              for (final c in active)
                _ConnectionCard(
                  connection: c,
                  statusLine: '${c.isDoctor ? s.sharingDoctor : s.sharingLab}'
                      '${c.confirmedAt != null ? ' · ${s.since(formatDate(c.confirmedAt!))}' : ''}',
                  statusColor: AppColors.accentMintText,
                  action: s.stopSharing,
                  busy: _busy.contains(c.id),
                  onAction: () => _end(c, ask: true),
                ),

            // 3. Отправленные запросы
            if (pending.isNotEmpty) ...[
              const SizedBox(height: 18),
              _Eyebrow(s.carePending),
              for (final c in pending)
                _ConnectionCard(
                  connection: c,
                  statusLine: s.careStatus(c.status),
                  statusColor: AppColors.textSecondary,
                  action: s.withdraw,
                  busy: _busy.contains(c.id),
                  onAction: () => _end(c),
                ),
            ],

            // 4. Предложения в городе
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: Text(s.suggestionsTitle, style: AppTheme.serif(28))),
                ActionChip(
                  avatar: const Icon(Icons.place_outlined, size: 16, color: AppColors.bgDark),
                  label: Text(_city ?? s.cityPlaceholder),
                  onPressed: _changeCity,
                  backgroundColor: AppColors.bgCard,
                  side: const BorderSide(color: AppColors.borderLight),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(_city == null ? s.noCity : s.suggestionsText(_city!),
                style: GoogleFonts.inter(fontSize: 13, height: 1.45, color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(s.doctors), icon: const Icon(Icons.medical_services_outlined)),
                ButtonSegment(value: true, label: Text(s.laboratories), icon: const Icon(Icons.biotech_outlined)),
              ],
              selected: {_showLabs},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _showLabs = v.first),
            ),
            const SizedBox(height: 12),
            if (_loadingSuggestions)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(color: AppColors.accentGreen)),
              )
            else if (!_showLabs) ...[
              if (suggestions.doctors.isEmpty) _Hint(s.noDoctors),
              for (final d in suggestions.doctors)
                _ProviderCard(
                  title: d.fullName,
                  subtitle: [d.specialty, d.workplace].where((x) => x.isNotEmpty).join(' · '),
                  count: s.patientCount(d.patientCount),
                  details: d.bio,
                  facts: {if (d.languages.isNotEmpty) s.languagesLabel: d.languages},
                  requested: hasOpen(true, d.id),
                  onRequest: () => _request(doctor: d),
                ),
            ] else ...[
              if (suggestions.laboratories.isEmpty) _Hint(s.noLabs),
              for (final l in suggestions.laboratories)
                _ProviderCard(
                  title: l.name,
                  subtitle: l.address,
                  count: s.patientCount(l.patientCount),
                  details: l.description,
                  facts: {
                    if (l.openingHours.isNotEmpty) s.hoursLabel: l.openingHours,
                    if (l.phone.isNotEmpty) s.phoneLabel: l.phone,
                  },
                  requested: hasOpen(false, l.id),
                  onRequest: () => _request(lab: l),
                ),
            ],

            // 5. История
            if (closed.isNotEmpty) ...[
              const SizedBox(height: 14),
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(s.careHistory, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600)),
                  children: [
                    for (final c in closed)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(c.provider.name, style: GoogleFonts.inter(fontSize: 14)),
                        subtitle: Text(
                          [
                            s.careStatus(c.status),
                            if ((c.endedAt ?? c.respondedAt ?? c.requestedAt) != null)
                              formatDate((c.endedAt ?? c.respondedAt ?? c.requestedAt)!),
                            if (c.providerNote.isNotEmpty) '${s.noteLabel}: ${c.providerNote}',
                          ].join(' · '),
                          style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Scaffold(appBar: AppBar(title: Text(s.careTitle)), body: body);
  }
}

/// «Dr. … accepted your request» — поделиться записями / разрешить лаборатории добавлять результаты.
class _DecisionCard extends StatelessWidget {
  const _DecisionCard({
    required this.connection,
    required this.busy,
    required this.onConfirm,
    required this.onRefuse,
  });

  final CareConnection connection;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onRefuse;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = connection;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgMint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accentGreen.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.actionNeeded.toUpperCase(), style: AppTheme.eyebrow(color: AppColors.accentMintText)),
          const SizedBox(height: 8),
          Text(s.acceptedTitle(c.provider.name), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
          if (c.provider.subtitle.isNotEmpty)
            Text(c.provider.subtitle, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Text(c.isDoctor ? s.shareDoctorText(c.provider.name) : s.shareLabText(c.provider.name),
              style: GoogleFonts.inter(fontSize: 14, height: 1.5)),
          if (c.providerNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${s.noteLabel}: ${c.providerNote}',
                style: GoogleFonts.inter(fontSize: 13, fontStyle: FontStyle.italic, color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 14),
          AppButton(label: c.isDoctor ? s.share : s.allow, tone: ButtonTone.dark, loading: busy, onPressed: onConfirm),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: busy ? null : onRefuse,
              child: Text(s.refuse, style: GoogleFonts.inter(color: AppColors.textSecondary)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.connection,
    required this.statusLine,
    required this.statusColor,
    required this.action,
    required this.busy,
    required this.onAction,
  });

  final CareConnection connection;
  final String statusLine;
  final Color statusColor;
  final String action;
  final bool busy;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = connection;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          _ProviderIcon(isDoctor: c.isDoctor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.provider.name, style: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w600)),
                Text(c.provider.subtitle.isNotEmpty ? c.provider.subtitle : (c.isDoctor ? s.doctor : s.laboratory),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.textSecondary)),
                const SizedBox(height: 3),
                Text(statusLine, style: GoogleFonts.inter(fontSize: 12.5, color: statusColor, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          busy
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              : TextButton(
                  onPressed: onAction,
                  child: Text(action, style: GoogleFonts.inter(fontSize: 13, color: AppColors.critical)),
                ),
        ],
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.details,
    required this.facts,
    required this.requested,
    required this.onRequest,
  });

  final String title;
  final String subtitle;
  final String count;
  final String details;
  final Map<String, String> facts;
  final bool requested;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600)),
          if (subtitle.isNotEmpty)
            Text(subtitle, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Text(count, style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.accentMintText, fontWeight: FontWeight.w500)),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(details, style: GoogleFonts.inter(fontSize: 13.5, height: 1.5)),
          ],
          for (final f in facts.entries)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '${f.key}: ', style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: f.value),
              ]), style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
            ),
          const SizedBox(height: 12),
          requested
              ? Row(
                  children: [
                    const Icon(Icons.check_circle_outline, size: 18, color: AppColors.accentGreen),
                    const SizedBox(width: 6),
                    Text(s.requested, style: GoogleFonts.inter(fontSize: 13.5, color: AppColors.accentMintText)),
                  ],
                )
              : AppButton(label: s.sendRequest, onPressed: onRequest),
        ],
      ),
    );
  }
}

class _RequestSheet extends StatefulWidget {
  const _RequestSheet({required this.name, required this.isDoctor});

  final String name;
  final bool isDoctor;

  @override
  State<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<_RequestSheet> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      // поднимаем лист над клавиатурой
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.requestTitle(widget.name), style: AppTheme.serif(26)),
              const SizedBox(height: 8),
              Text(widget.isDoctor ? s.requestDoctorText : s.requestLabText,
                  style: GoogleFonts.inter(fontSize: 13.5, height: 1.5, color: AppColors.textSecondary)),
              if (widget.isDoctor) ...[
                const SizedBox(height: 16),
                LabeledField(
                  label: s.messageLabel,
                  controller: _message,
                  hint: s.messagePlaceholder,
                  maxLength: 300,
                  textInputAction: TextInputAction.done,
                ),
              ],
              const SizedBox(height: 18),
              AppButton(label: s.sendRequest, onPressed: () => Navigator.of(context).pop(_message.text)),
              const SizedBox(height: 4),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.cancel, style: GoogleFonts.inter(color: AppColors.textSecondary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProviderIcon extends StatelessWidget {
  const _ProviderIcon({required this.isDoctor});

  final bool isDoctor;

  @override
  Widget build(BuildContext context) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: AppColors.bgMint, borderRadius: BorderRadius.circular(12)),
        child: Icon(isDoctor ? Icons.medical_services_outlined : Icons.biotech_outlined, color: AppColors.bgDark),
      );
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text.toUpperCase(), style: AppTheme.eyebrow()),
      );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.bgPanel, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: GoogleFonts.inter(fontSize: 13.5, height: 1.5, color: AppColors.textSecondary)),
      );
}
