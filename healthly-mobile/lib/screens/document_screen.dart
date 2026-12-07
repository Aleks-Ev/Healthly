import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/records_notifier.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/analysis_view.dart';
import '../widgets/buttons.dart';
import '../widgets/indicator_widgets.dart';
import 'documents_screen.dart';

/// Документ: оригинал, сохранённые показатели и AI-анализ («ИИ предлагает, человек подтверждает»).
class DocumentScreen extends StatefulWidget {
  const DocumentScreen({super.key, required this.documentId, this.autoAnalyze = false});

  final int documentId;

  /// Сразу после загрузки — запустить анализ без лишнего нажатия.
  final bool autoAnalyze;

  @override
  State<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<DocumentScreen> {
  DocumentDetails? _details;
  DocumentAnalysis? _analysis;
  ApiException? _loadError;
  bool _loading = true;

  bool _analyzing = false;
  String? _analysisError;
  bool _openingFile = false;

  // Берём один раз: после await контекст может быть уже неактивен
  late final ApiClient _api = context.read<ApiClient>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _api.document(widget.documentId),
        _api.analysis(widget.documentId),
      ]);
      if (!mounted) return;
      setState(() {
        _details = results[0] as DocumentDetails;
        _analysis = results[1] as DocumentAnalysis?;
        _loadError = null;
      });
      if (widget.autoAnalyze && _analysis == null) _analyze();
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _analyze({bool force = false}) async {
    final s = S.read(context);
    setState(() {
      _analyzing = true;
      _analysisError = null;
    });
    try {
      final analysis = await _api.analyze(widget.documentId, force: force);
      if (!mounted) return;
      setState(() => _analysis = analysis);
      if (analysis.criticalCount > 0 && !analysis.isConfirmed) _showCriticalAlert(analysis);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _analysisError = e.isNetwork
            ? s.networkError
            : e.statusCode == 503
                ? s.aiUnavailable
                : e.message(s.unexpectedError); // 422 — сервер объясняет, что не так с фото
      });
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  /// Сервер пока не шлёт push — показываем предупреждение в приложении (MOBILE_HANDOFF.md, AI analysis).
  void _showCriticalAlert(DocumentAnalysis analysis) {
    final s = S.read(context);
    final critical = analysis.indicators.where((i) => i.isCritical).toList();
    final allUncertain = critical.every((i) => i.needsCheck);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgPrimary,
        icon: const Icon(Icons.warning_amber_rounded, color: AppColors.critical, size: 36),
        title: Text(allUncertain ? s.possibleCritical : s.criticalTitle,
            textAlign: TextAlign.center, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 18)),
        content: Text(
          '${critical.map((i) => '${i.testName}: ${i.value} ${i.unit}'.trim()).join('\n')}\n\n${s.criticalAction}',
          style: GoogleFonts.inter(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK', style: GoogleFonts.inter(color: AppColors.critical, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(List<ConfirmedIndicator> rows) async {
    final s = S.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final records = context.read<RecordsNotifier>();
    final details = await _api.confirmAnalysis(widget.documentId, rows); // ошибки показывает AnalysisView
    final analysis = await _api.analysis(widget.documentId);
    if (!mounted) return;
    setState(() {
      _details = details;
      _analysis = analysis;
    });
    records.changed();
    messenger.showSnackBar(SnackBar(content: Text(s.valuesSaved)));
  }

  Future<void> _reanalyze() async {
    final s = S.read(context);
    final ok = await _confirmDialog(s.analyzeAgain, s.analyzeAgainText, s.analyzeAgain);
    if (ok) _analyze(force: true);
  }

  Future<void> _delete() async {
    final s = S.read(context);
    final ok = await _confirmDialog(s.deleteConfirmTitle, s.deleteConfirmText, s.delete, destructive: true);
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final records = context.read<RecordsNotifier>();
    try {
      await _api.deleteDocument(widget.documentId);
      records.changed();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(s.documentDeleted)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.isNetwork ? s.networkError : e.message(s.unexpectedError))));
    }
  }

  /// Файл отдаётся только с токеном: скачиваем сами. Фото показываем в приложении, PDF — во внешнем просмотрщике.
  Future<void> _openOriginal() async {
    final details = _details;
    if (details == null || _openingFile) return;
    final s = S.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _openingFile = true);
    try {
      final bytes = await _api.downloadFile(widget.documentId);
      if (details.document.isPdf) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/healthly-document-${widget.documentId}.pdf');
        await file.writeAsBytes(bytes, flush: true);
        final result = await OpenFilex.open(file.path, type: 'application/pdf');
        if (result.type != ResultType.done) messenger.showSnackBar(SnackBar(content: Text(s.openFileError)));
      } else {
        navigator.push(MaterialPageRoute<void>(
          builder: (_) => _ImageViewer(title: details.document.originalFileName, bytes: bytes),
        ));
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.isNetwork ? s.networkError : e.message(s.unexpectedError))));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.openFileError)));
    } finally {
      if (mounted) setState(() => _openingFile = false);
    }
  }

  Future<bool> _confirmDialog(String title, String text, String action, {bool destructive = false}) async {
    final s = S.read(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgPrimary,
        title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 18)),
        content: Text(text, style: GoogleFonts.inter(fontSize: 14, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel, style: GoogleFonts.inter(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action,
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, color: destructive ? AppColors.critical : AppColors.bgDark)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final details = _details;
    final analysis = _analysis;

    Widget body;
    if (details == null && _loading) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
    } else if (details == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _loadError?.isNetwork ?? true ? s.networkError : _loadError!.message(s.unexpectedError),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              AppButton(
                label: s.retry,
                arrow: false,
                expand: false,
                onPressed: () {
                  setState(() => _loading = true);
                  _load();
                },
              ),
            ],
          ),
        ),
      );
    } else {
      final document = details.document;
      // Сохранённые показатели показываем, когда нет черновика (иначе их видно в самом анализе после подтверждения)
      final showResults = details.results.isNotEmpty && (analysis == null || analysis.isConfirmed);
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          Text(document.originalFileName, style: AppTheme.serif(28)),
          const SizedBox(height: 8),
          Row(
            children: [
              DocumentStatusChip(status: document.status),
              const SizedBox(width: 10),
              if (document.uploadDate != null)
                Expanded(
                  child: Text(s.uploadedOn(formatDate(document.uploadDate!)),
                      style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _openingFile ? null : _openOriginal,
            icon: _openingFile
                ? const SizedBox(
                    width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgDark))
                : Icon(document.isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined),
            label: Text(s.viewOriginal),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.bgDark,
              side: const BorderSide(color: AppColors.borderLight),
              backgroundColor: AppColors.bgCard,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 20),
          if (showResults) ...[
            _SectionTitle(s.testResults),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < details.results.length; i++) ...[
                    if (i > 0) const Divider(),
                    ResultRow.fromResult(details.results[i]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
          _SectionTitle(s.aiAnalysis),
          AnalysisView(
            // новый анализ — новое состояние правок
            key: ValueKey(analysis?.analyzedAt?.toIso8601String() ?? 'none'),
            analysis: analysis,
            analyzing: _analyzing,
            error: _analysisError,
            existingResultsCount: details.results.length,
            onAnalyze: () => _analyze(),
            onConfirm: _confirm,
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (details != null)
            PopupMenuButton<String>(
              color: AppColors.bgPrimary,
              onSelected: (value) => switch (value) {
                'reanalyze' => _reanalyze(),
                'delete' => _delete(),
                _ => null,
              },
              itemBuilder: (_) => [
                if (analysis != null && !_analyzing)
                  PopupMenuItem(value: 'reanalyze', child: Text(s.analyzeAgain)),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(s.deleteDocument, style: const TextStyle(color: AppColors.critical)),
                ),
              ],
            ),
        ],
      ),
      body: body,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text.toUpperCase(), style: AppTheme.eyebrow()),
      );
}

class _ImageViewer extends StatelessWidget {
  const _ImageViewer({required this.title, required this.bytes});

  final String title;
  final List<int> bytes;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 15)),
        ),
        body: InteractiveViewer(
          maxScale: 6,
          child: Center(child: Image.memory(Uint8List.fromList(bytes))),
        ),
      );
}
