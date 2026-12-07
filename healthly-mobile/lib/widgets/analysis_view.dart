import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'buttons.dart';
import 'form_widgets.dart';

const _amberBg = Color(0xFFFBF1DC);
const _amberFg = Color(0xFF8A5A00);

/// Блок AI-анализа на экране документа, как на сайте (DocumentAnalysisCard.tsx):
///   1. «Analyze with AI» → сервер сохраняет черновик;
///   2. человек сверяет значения с бланком: правит, удаляет лишние строки, отмечает сомнительные (confidence ≤ 0.4);
///   3. «Confirm & save» → показатели попадают в историю и графики.
class AnalysisView extends StatefulWidget {
  const AnalysisView({
    super.key,
    required this.analysis,
    required this.analyzing,
    required this.error,
    required this.existingResultsCount,
    required this.onAnalyze,
    required this.onConfirm,
  });

  final DocumentAnalysis? analysis;
  final bool analyzing;
  final String? error;
  final int existingResultsCount;
  final VoidCallback onAnalyze;
  final Future<void> Function(List<ConfirmedIndicator> rows) onConfirm;

  @override
  State<AnalysisView> createState() => _AnalysisViewState();
}

class _EditableRow {
  _EditableRow(this.indicator)
      : name = TextEditingController(text: indicator.testName),
        value = TextEditingController(text: indicator.value),
        unit = TextEditingController(text: indicator.unit);

  final AnalyzedIndicator indicator;
  final TextEditingController name;
  final TextEditingController value;
  final TextEditingController unit;
  bool checked = false;
  bool removed = false;

  bool get edited =>
      name.text != indicator.testName || value.text != indicator.value || unit.text != indicator.unit;

  /// Сомнительное значение нужно отметить как проверенное или исправить
  bool get blocksConfirm => indicator.needsCheck && !checked && !edited;

  void dispose() {
    name.dispose();
    value.dispose();
    unit.dispose();
  }
}

class _AnalysisViewState extends State<AnalysisView> {
  late final List<_EditableRow> _rows =
      (widget.analysis?.indicators ?? const <AnalyzedIndicator>[]).map(_EditableRow.new).toList();
  bool _saving = false;
  String? _saveError;

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  List<_EditableRow> get _active => _rows.where((r) => !r.removed).toList();

  Future<void> _save() async {
    final s = S.read(context);
    final active = _active;
    if (widget.existingResultsCount > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.bgPrimary,
          title: Text(s.replaceTitle, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 18)),
          content: Text(s.replaceText(widget.existingResultsCount, active.length),
              style: GoogleFonts.inter(fontSize: 14, height: 1.5)),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s.cancel)),
            TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(s.replace)),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.onConfirm([
        for (final row in active)
          ConfirmedIndicator(
            testName: row.name.text.trim(),
            value: row.value.text.trim(),
            unit: row.unit.text.trim(),
            referenceRange: row.indicator.referenceRange,
          ),
      ]);
    } on ApiException catch (e) {
      if (mounted) setState(() => _saveError = e.isNetwork ? s.networkError : e.message(s.unexpectedError));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final analysis = widget.analysis;

    if (analysis == null) {
      return _Panel(
        child: widget.analyzing
            ? _Analyzing(text: s.analyzing)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_outlined, color: AppColors.accentGreen),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(s.analyzeIntro,
                            style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textPrimary)),
                      ),
                    ],
                  ),
                  if (widget.error != null) ...[const SizedBox(height: 14), ErrorBanner(widget.error!)],
                  const SizedBox(height: 16),
                  AppButton(label: s.analyzeWithAi, onPressed: widget.onAnalyze),
                ],
              ),
      );
    }

    final confirmed = analysis.isConfirmed;
    final active = _active;
    final unchecked = active.where((r) => r.blocksConfirm).length;
    final hasEmpty = active.any((r) => r.name.text.trim().isEmpty || r.value.text.trim().isEmpty);
    final canConfirm = active.isNotEmpty && unchecked == 0 && !hasEmpty && !_saving;
    final critical = analysis.indicators.where((i) => i.isCritical).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.analyzing) ...[_Panel(child: _Analyzing(text: s.analyzing)), const SizedBox(height: 12)],
        if (widget.error != null) ...[ErrorBanner(widget.error!), const SizedBox(height: 12)],

        if (confirmed)
          _Note(
            icon: Icons.check_circle_outline,
            text: s.confirmedOn(formatDate(analysis.confirmedAt!)),
            bg: AppColors.accentMint,
            fg: AppColors.accentMintText,
          )
        else
          _Note(
            icon: Icons.fact_check_outlined,
            text: analysis.indicators.any((i) => i.needsCheck) ? '${s.draftNote} ${s.checkValuesNote}' : s.draftNote,
            bg: AppColors.bgPanel,
            fg: AppColors.accentMintText,
          ),

        if (analysis.patientDataNote != null) ...[
          const SizedBox(height: 10),
          _Note(icon: Icons.info_outline, text: analysis.patientDataNote!, bg: _amberBg, fg: _amberFg),
        ],

        if (!confirmed && critical.isNotEmpty) ...[
          const SizedBox(height: 10),
          _CriticalBanner(items: critical),
        ],

        if (!confirmed) ...[
          const SizedBox(height: 14),
          for (final row in _rows)
            if (!row.removed)
              _RowEditor(
                row: row,
                onChanged: () => setState(() {}),
                onRemove: () => setState(() => row.removed = true),
              ),
          const SizedBox(height: 4),
          Text(
            unchecked > 0 ? s.stillNeedChecking(unchecked) : s.editedNote,
            style: GoogleFonts.inter(fontSize: 12.5, color: unchecked > 0 ? _amberFg : AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (_saveError != null) ...[ErrorBanner(_saveError!), const SizedBox(height: 12)],
          AppButton(label: s.confirmSave, loading: _saving, onPressed: canConfirm ? _save : null),
        ],

        if (analysis.summary.isNotEmpty) ...[
          const SizedBox(height: 22),
          _Heading(s.summary),
          Text(analysis.summary, style: GoogleFonts.inter(fontSize: 14, height: 1.55)),
        ],
        if (analysis.recommendations.isNotEmpty) ...[
          const SizedBox(height: 18),
          _Heading(s.recommendations),
          for (final r in analysis.recommendations)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: GoogleFonts.inter(fontSize: 14, color: AppColors.accentGreen)),
                  Expanded(child: Text(r, style: GoogleFonts.inter(fontSize: 14, height: 1.5))),
                ],
              ),
            ),
        ],
        if (analysis.suggestedSpecialists.isNotEmpty) ...[
          const SizedBox(height: 18),
          _Heading(s.suggestedSpecialists),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sp in analysis.suggestedSpecialists)
                _Pill(label: sp, bg: AppColors.bgSecondary, fg: AppColors.bgDark),
            ],
          ),
        ],
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 12),
        Text(
          analysis.isMock ? '${analysis.disclaimer} ${s.demoNote}' : analysis.disclaimer,
          style: GoogleFonts.inter(fontSize: 12, height: 1.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _RowEditor extends StatelessWidget {
  const _RowEditor({required this.row, required this.onChanged, required this.onRemove});

  final _EditableRow row;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final i = row.indicator;
    final (bg, border) = i.isCritical
        ? (AppColors.criticalBg, AppColors.critical.withValues(alpha: 0.4))
        : i.needsCheck
            ? (_amberBg, _amberFg.withValues(alpha: 0.3))
            : (AppColors.bgCard, AppColors.borderLight);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _CellField(controller: row.name, label: s.testLabel, onChanged: onChanged, bold: true)),
              IconButton(
                tooltip: s.remove,
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _CellField(
                    controller: row.value,
                    label: s.valueLabel,
                    onChanged: onChanged,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _CellField(controller: row.unit, label: s.unitLabel, onChanged: onChanged)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.reference}: ${i.referenceRange.isEmpty ? '—' : i.referenceRange}',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
                _statusPill(s),
              ],
            ),
          ),
          if (i.needsCheck && !row.edited)
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 8),
              child: ConsentTile(
                value: row.checked,
                text: s.checkedThisValue,
                onChanged: (v) {
                  row.checked = v;
                  onChanged();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusPill(S s) {
    final i = row.indicator;
    if (row.edited) return _Pill(label: s.edited, bg: AppColors.bgSecondary, fg: AppColors.textSecondary);
    if (i.isCritical) return _Pill(label: s.critical, bg: AppColors.critical, fg: Colors.white);
    if (i.isAbnormal == null) {
      return i.needsCheck
          ? _Pill(label: s.checkValue, bg: _amberFg, fg: Colors.white)
          : _Pill(label: s.unknown, bg: AppColors.bgSecondary, fg: AppColors.textSecondary);
    }
    return i.isAbnormal!
        ? _Pill(label: s.outOfRange, bg: AppColors.abnormalBg, fg: AppColors.abnormal)
        : _Pill(label: s.withinRange, bg: AppColors.accentMint, fg: AppColors.accentMintText);
  }
}

class _CellField extends StatelessWidget {
  const _CellField({
    required this.controller,
    required this.label,
    required this.onChanged,
    this.keyboardType,
    this.bold = false,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;
  final TextInputType? keyboardType;
  final bool bold;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: keyboardType,
        onChanged: (_) => onChanged(),
        style: GoogleFonts.inter(fontSize: 14.5, fontWeight: bold ? FontWeight.w600 : FontWeight.w400),
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          labelStyle: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.borderLight),
          ),
        ),
      );
}

class _CriticalBanner extends StatelessWidget {
  const _CriticalBanner({required this.items});

  final List<AnalyzedIndicator> items;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.criticalBg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.critical),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final i in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${i.needsCheck ? s.possibleCritical : s.criticalTitle}: ${i.testName} ${i.value} ${i.unit}'.trim(),
                      style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.critical),
                    ),
                  ),
                Text(s.criticalAction,
                    style: GoogleFonts.inter(fontSize: 13.5, height: 1.45, color: AppColors.critical)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.bgMint, borderRadius: BorderRadius.circular(20)),
        child: child,
      );
}

class _Analyzing extends StatelessWidget {
  const _Analyzing({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.bgDark),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(text, style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.accentMintText)),
          ),
        ],
      );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, required this.bg, required this.fg});

  final IconData icon;
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: GoogleFonts.inter(fontSize: 13.5, height: 1.5, color: fg))),
          ],
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600)),
      );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg)),
      );
}
