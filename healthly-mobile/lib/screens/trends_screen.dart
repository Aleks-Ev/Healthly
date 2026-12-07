import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../state/records_notifier.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/buttons.dart';
import '../widgets/indicator_widgets.dart';
import '../widgets/trend_chart.dart';
import 'document_screen.dart';

enum _Period { all, months12, months6 }

/// Вкладка «Trends»: динамика одного показателя (у показателей разные единицы — на графике всегда один).
class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key, required this.onUpload});

  final VoidCallback onUpload;

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> {
  List<IndicatorTrend>? _trends;
  ApiException? _error;
  bool _loading = true;
  late final RecordsNotifier _records;

  String? _selectedName;
  _Period _period = _Period.all;
  int? _selectedPoint; // null — последняя точка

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
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final user = auth.user ?? await api.me();
      final trends = await api.trends(user.id);
      if (!mounted) return;
      setState(() {
        _trends = trends;
        // Показатель по умолчанию — первый, у которого уже есть линия (≥ 2 точки)
        if (_selectedName == null || !trends.any((t) => t.testName == _selectedName)) {
          final chartable = trends.where((t) => t.points.length >= 2);
          _selectedName = chartable.isNotEmpty ? chartable.first.testName : (trends.isEmpty ? null : trends.first.testName);
          _selectedPoint = null;
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<TrendPoint> _filtered(IndicatorTrend trend) {
    final months = switch (_period) {
      _Period.all => null,
      _Period.months12 => 12,
      _Period.months6 => 6,
    };
    if (months == null) return trend.points;
    final now = DateTime.now();
    final from = DateTime(now.year, now.month - months, now.day);
    return trend.points.where((p) => p.measuredAt.isAfter(from)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final trends = _trends;

    Widget body;
    if (trends == null && _loading) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
    } else if (trends == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error?.isNetwork ?? true ? s.networkError : _error!.message(s.unexpectedError),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              AppButton(label: s.retry, arrow: false, expand: false, onPressed: _load),
            ],
          ),
        ),
      );
    } else if (!trends.any((t) => t.points.length >= 2)) {
      body = _EmptyTrends(onUpload: widget.onUpload);
    } else {
      final trend = trends.firstWhere((t) => t.testName == _selectedName, orElse: () => trends.first);
      body = RefreshIndicator(
        color: AppColors.accentGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            _IndicatorChips(
              trends: trends,
              selected: trend.testName,
              onSelect: (name) => setState(() {
                _selectedName = name;
                _selectedPoint = null;
              }),
            ),
            const SizedBox(height: 14),
            _TrendCard(
              trend: trend,
              points: _filtered(trend),
              period: _period,
              selectedPoint: _selectedPoint,
              onPeriod: (p) => setState(() {
                _period = p;
                _selectedPoint = null;
              }),
              onSelectPoint: (i) => setState(() => _selectedPoint = i),
            ),
            const SizedBox(height: 22),
            Text(s.measurements.toUpperCase(), style: AppTheme.eyebrow()),
            const SizedBox(height: 10),
            _MeasurementsList(trend: trend),
          ],
        ),
      );
    }

    return Scaffold(appBar: AppBar(title: Text(s.navTrends)), body: body);
  }
}

/// Переключатель показателей — горизонтальная лента чипов.
class _IndicatorChips extends StatelessWidget {
  const _IndicatorChips({required this.trends, required this.selected, required this.onSelect});

  final List<IndicatorTrend> trends;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: trends.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final t = trends[i];
          final isSelected = t.testName == selected;
          final hasIssue = t.points.isNotEmpty && t.points.last.isAbnormal;
          return ChoiceChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasIssue) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: t.points.last.isCritical ? AppColors.critical : AppColors.abnormal,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(t.testName),
              ],
            ),
            selected: isSelected,
            showCheckmark: false,
            onSelected: (_) => onSelect(t.testName),
            labelStyle: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
            backgroundColor: AppColors.bgCard,
            selectedColor: AppColors.bgDark,
            side: BorderSide(color: isSelected ? AppColors.bgDark : AppColors.borderLight),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          );
        },
      ),
    );
  }
}

/// Карточка «Your health over time» из макета: крупное значение, изменение, период и график.
class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.trend,
    required this.points,
    required this.period,
    required this.selectedPoint,
    required this.onPeriod,
    required this.onSelectPoint,
  });

  final IndicatorTrend trend;
  final List<TrendPoint> points;
  final _Period period;
  final int? selectedPoint;
  final ValueChanged<_Period> onPeriod;
  final ValueChanged<int> onSelectPoint;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final index = points.isEmpty ? -1 : (selectedPoint ?? points.length - 1).clamp(0, points.length - 1).toInt();
    final current = index >= 0 ? points[index] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(color: AppColors.bgMint, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(color: AppColors.bgPanel, shape: BoxShape.circle),
                child: const Icon(Icons.show_chart, size: 18, color: AppColors.bgDark),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trend.testName, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(s.healthOverTime.toUpperCase(),
                        style: AppTheme.eyebrow().copyWith(fontSize: 10, letterSpacing: 1)),
                  ],
                ),
              ),
              _PeriodMenu(period: period, onChanged: onPeriod),
            ],
          ),
          const SizedBox(height: 14),
          if (current != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatNumber(current.value),
                    style: AppTheme.serif(46,
                        weight: FontWeight.w600,
                        color: current.isCritical
                            ? AppColors.critical
                            : current.isAbnormal
                                ? AppColors.abnormal
                                : AppColors.textPrimary)),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(trend.unit, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: StatusBadge(isAbnormal: current.isAbnormal, isCritical: current.isCritical),
                ),
              ],
            ),
            Text(
              [
                formatDate(current.measuredAt),
                if (index > 0) s.changeSince(_delta(current.value - points.first.value), formatMonthYear(points.first.measuredAt, s)),
              ].join(' · '),
              style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.accentMintText),
            ),
            const SizedBox(height: 12),
          ],
          if (trend.points.length < 2)
            _Hint(s.needTwoPoints)
          else if (points.length < 2)
            _Hint(s.noPointsInPeriod)
          else
            TrendChart(
              points: points,
              referenceMin: trend.referenceMin,
              referenceMax: trend.referenceMax,
              xLabel: (d) => formatMonthYear(d, s),
              normalLabel: s.normalBand,
              selectedIndex: index,
              onSelect: onSelectPoint,
            ),
          if (trend.referenceRange.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${s.reference}: ${trend.referenceRange} ${trend.unit}'.trim(),
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }

  static String _delta(double d) {
    final sign = d > 0 ? '+' : (d < 0 ? '−' : '±');
    return '$sign${formatNumber(double.parse(d.abs().toStringAsFixed(2)))}';
  }
}

class _PeriodMenu extends StatelessWidget {
  const _PeriodMenu({required this.period, required this.onChanged});

  final _Period period;
  final ValueChanged<_Period> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    String label(_Period p) => switch (p) {
          _Period.all => s.periodAll,
          _Period.months12 => s.period12,
          _Period.months6 => s.period6,
        };
    return PopupMenuButton<_Period>(
      initialValue: period,
      onSelected: onChanged,
      color: AppColors.bgPrimary,
      itemBuilder: (_) => [for (final p in _Period.values) PopupMenuItem(value: p, child: Text(label(p)))],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label(period), style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w500)),
            const SizedBox(width: 4),
            const Icon(Icons.expand_more, size: 16, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _MeasurementsList extends StatelessWidget {
  const _MeasurementsList({required this.trend});

  final IndicatorTrend trend;

  @override
  Widget build(BuildContext context) {
    final points = trend.points.reversed.toList(); // новые сверху
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < points.length; i++) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => DocumentScreen(documentId: points[i].documentId)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(formatDate(points[i].measuredAt),
                          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary)),
                    ),
                    Text('${formatNumber(points[i].value)} ${trend.unit}'.trim(),
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: points[i].isCritical
                              ? AppColors.critical
                              : points[i].isAbnormal
                                  ? AppColors.abnormal
                                  : AppColors.textPrimary,
                        )),
                    const SizedBox(width: 10),
                    StatusBadge(isAbnormal: points[i].isAbnormal, isCritical: points[i].isCritical),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.bgPanel, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: GoogleFonts.inter(fontSize: 13.5, height: 1.5, color: AppColors.textSecondary)),
      );
}

/// Пустое состояние: пример графика с пометкой «Sample data» (как на сайте) и кнопка загрузки.
class _EmptyTrends extends StatefulWidget {
  const _EmptyTrends({required this.onUpload});

  final VoidCallback onUpload;

  @override
  State<_EmptyTrends> createState() => _EmptyTrendsState();
}

class _EmptyTrendsState extends State<_EmptyTrends> {
  static final _demo = [
    ('2026-01-15', 5.9, true),
    ('2026-03-12', 5.7, true),
    ('2026-05-20', 5.4, false),
    ('2026-07-18', 5.1, false),
    ('2026-09-30', 4.9, false),
  ]
      .map((p) => TrendPoint(
            documentId: 0,
            measuredAt: DateTime.parse(p.$1),
            value: p.$2,
            isAbnormal: p.$3,
            isCritical: false,
          ))
      .toList();

  int _selected = 4;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text(s.trendsEmptyTitle, style: AppTheme.serif(34)),
        const SizedBox(height: 10),
        Text(s.trendsEmptyText, style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          decoration: BoxDecoration(color: AppColors.bgMint, borderRadius: BorderRadius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Glucose', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(20)),
                    child: Text(s.sampleData,
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Opacity(
                opacity: 0.85,
                child: TrendChart(
                  points: _demo,
                  referenceMin: 3.9,
                  referenceMax: 5.6,
                  xLabel: (d) => formatMonthYear(d, s),
                  normalLabel: s.normalBand,
                  selectedIndex: _selected,
                  onSelect: (i) => setState(() => _selected = i),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AppButton(label: s.uploadReport, tone: ButtonTone.dark, onPressed: widget.onUpload),
      ],
    );
  }
}
