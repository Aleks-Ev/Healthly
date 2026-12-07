import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../state/notifications_controller.dart';
import '../state/records_notifier.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/buttons.dart';
import '../widgets/indicator_widgets.dart';
import 'care_screen.dart';
import 'healthly_id_screen.dart';
import 'notifications_screen.dart';

/// Главный экран: Healthly ID и карточка «Your blood, decoded» на реальных данных
/// из GET /api/users/{id}/report (в макете это пример с лендинга).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenDocuments});

  final VoidCallback onOpenDocuments;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HealthReport? _report;
  List<CareConnection>? _care; // null — не загрузилось (карточку ухода не показываем)
  ApiException? _error;
  bool _loading = true;

  late final RecordsNotifier _records;

  @override
  void initState() {
    super.initState();
    _records = context.read<RecordsNotifier>()..addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _records.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    final auth = context.read<AuthController>();
    // При первом запуске _loading уже true — setState не нужен (мы ещё в initState)
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      // Профиля может не быть, если приложение запустили без сети
      final user = auth.user ?? await api.me();
      final report = await api.report(user.id);
      List<CareConnection>? care;
      try {
        care = await api.careConnections();
      } on ApiException catch (_) {
        care = null; // не критично для главного экрана
      }
      if (!mounted) return;
      auth.updateUser(report.user);
      setState(() {
        _report = report;
        _care = care;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCare() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CareScreen()));
    if (mounted) _load();
  }

  Future<void> _openNotifications() async {
    final counter = context.read<NotificationsController>();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()));
    counter.refresh();
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = context.watch<AuthController>().user;
    final report = _report;

    Widget body;
    if (report == null && _loading) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
    } else if (report == null) {
      body = _ErrorState(
        message: _error?.isNetwork ?? true ? s.networkError : _error!.message(s.unexpectedError),
        onRetry: _load,
      );
    } else {
      body = RefreshIndicator(
        color: AppColors.accentGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(s.hello(user?.firstName ?? report.user.firstName), style: AppTheme.serif(38)),
                ),
                _Bell(onOpen: _openNotifications),
              ],
            ),
            const SizedBox(height: 6),
            Text(s.homeSubtitle, style: GoogleFonts.inter(fontSize: 14, height: 1.45, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            if (report.indicators.any((i) => i.isCritical)) ...[
              _CriticalBanner(text: s.criticalBanner),
              const SizedBox(height: 16),
            ],
            if (report.user.patientCode != null) ...[
              _HealthlyIdCard(code: report.user.patientCode!),
              const SizedBox(height: 16),
            ],
            if (_care != null) ...[
              _CareCard(connections: _care!, onOpen: _openCare),
              const SizedBox(height: 16),
            ],
            if (report.indicators.isEmpty)
              _EmptyCard(onUpload: widget.onOpenDocuments)
            else
              _BloodCard(report: report),
            const SizedBox(height: 16),
            _StatsRow(report: report),
          ],
        ),
      );
    }

    return Scaffold(body: SafeArea(child: body));
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.color = AppColors.bgCard, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final Color color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: color == AppColors.bgCard ? Border.all(color: AppColors.borderLight) : null,
        ),
        child: child,
      );
}

class _CriticalBanner extends StatelessWidget {
  const _CriticalBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.criticalBg, borderRadius: BorderRadius.circular(16)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.critical),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: GoogleFonts.inter(
                      fontSize: 14, height: 1.45, fontWeight: FontWeight.w500, color: AppColors.critical)),
            ),
          ],
        ),
      );
}

class _HealthlyIdCard extends StatelessWidget {
  const _HealthlyIdCard({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => HealthlyIdScreen(code: code))),
        child: _Card(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.healthlyId.toUpperCase(), style: AppTheme.eyebrow()),
                    const SizedBox(height: 6),
                    Text(code,
                        style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: 1.5)),
                    const SizedBox(height: 4),
                    Text(s.healthlyIdHint, style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: QrImageView(
                  data: code,
                  size: 64,
                  padding: EdgeInsets.zero,
                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.textPrimary),
                  dataModuleStyle:
                      const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Карточка «Your blood, decoded» из макета.
class _BloodCard extends StatelessWidget {
  const _BloodCard({required this.report});

  final HealthReport report;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final indicators = report.indicators;
    final inRange = indicators.where((i) => !i.isAbnormal).length;
    final latest = indicators
        .map((i) => i.measuredAt)
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

    return _Card(
      color: AppColors.bgMint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(color: AppColors.bgPanel, shape: BoxShape.circle),
                child: const Icon(Icons.water_drop_outlined, size: 18, color: AppColors.bgDark),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.bloodTitle, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
                    if (latest != null)
                      Text(s.latestResults(formatShortDate(latest, s)).toUpperCase(),
                          style: AppTheme.eyebrow().copyWith(fontSize: 10, letterSpacing: 1)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(inRange == indicators.length ? s.headingGood : s.headingAttention, style: AppTheme.serif(32)),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                inRange == indicators.length ? Icons.check_circle_outline : Icons.info_outline,
                size: 16,
                color: AppColors.accentMintText,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(s.inRange(inRange, indicators.length),
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.accentMintText)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(color: AppColors.bgPanel, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                for (var i = 0; i < indicators.length; i++) ...[
                  if (i > 0) const Divider(),
                  ResultRow.fromIndicator(indicators[i]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(s.bloodFooter, style: GoogleFonts.inter(fontSize: 12.5, height: 1.45, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.report});

  final HealthReport report;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget stat(String label, int value, {bool highlight = false}) => Expanded(
          child: _Card(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value',
                    style: AppTheme.serif(32,
                        weight: FontWeight.w600, color: highlight ? AppColors.abnormal : AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        );

    return Row(
      children: [
        stat(s.statDocuments, report.documentsCount),
        const SizedBox(width: 10),
        stat(s.statResults, report.resultsCount),
        const SizedBox(width: 10),
        stat(s.statOutOfRange, report.abnormalCount, highlight: report.abnormalCount > 0),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.onUpload});

  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return _Card(
      color: AppColors.bgMint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.emptyTitle, style: AppTheme.serif(30)),
          const SizedBox(height: 10),
          Text(s.emptyText, style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
          const SizedBox(height: 18),
          AppButton(label: s.navDocuments, tone: ButtonTone.dark, onPressed: onUpload),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            AppButton(label: s.retry, arrow: false, expand: false, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

/// Колокольчик с числом непрочитанных.
class _Bell extends StatelessWidget {
  const _Bell({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final unread = context.watch<NotificationsController>().unread;
    return IconButton(
      tooltip: s.notificationsTitle,
      onPressed: onOpen,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 9 ? '9+' : '$unread'),
        backgroundColor: AppColors.critical,
        child: const Icon(Icons.notifications_none, color: AppColors.textPrimary, size: 26),
      ),
    );
  }
}

/// Врачи и лаборатории на главном: «нужно ваше решение», «соберите команду» или кто уже подключён.
class _CareCard extends StatelessWidget {
  const _CareCard({required this.connections, required this.onOpen});

  final List<CareConnection> connections;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final waiting = connections.where((c) => c.status == CareStatus.accepted).toList();
    final active = connections.where((c) => c.status == CareStatus.active).toList();
    final anyOpen = connections.any((c) => c.isOpen);

    if (waiting.isNotEmpty) {
      final c = waiting.first;
      return _Card(
        color: AppColors.bgMint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.actionNeeded.toUpperCase(), style: AppTheme.eyebrow(color: AppColors.accentMintText)),
            const SizedBox(height: 8),
            Text(s.acceptedTitle(c.provider.name), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            AppButton(label: c.isDoctor ? s.share : s.allow, tone: ButtonTone.dark, onPressed: onOpen),
          ],
        ),
      );
    }

    if (!anyOpen) {
      return _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.careWelcomeTitle, style: AppTheme.serif(28)),
            const SizedBox(height: 8),
            Text(s.careWelcomeText, style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            AppButton(label: s.careTitle, onPressed: onOpen),
          ],
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onOpen,
        child: _Card(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Row(
            children: [
              const Icon(Icons.groups_outlined, color: AppColors.accentGreen),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.careTitle, style: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w600)),
                    Text(
                      active.isEmpty ? s.careStatus(CareStatus.requested) : active.map((c) => c.provider.name).join(', '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
