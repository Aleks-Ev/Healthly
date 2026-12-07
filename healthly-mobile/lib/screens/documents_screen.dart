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
import 'document_screen.dart';
import 'upload_flow.dart';

/// Вкладка «Документы»: список загруженных анализов и кнопка загрузки.
class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  List<MedicalDocument>? _documents;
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
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final user = auth.user ?? await api.me();
      final documents = await api.documents(user.id);
      if (mounted) setState(() => _documents = documents);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _upload() async {
    final uploaded = await pickAndUploadDocument(context);
    if (uploaded == null || !mounted) return;
    // Сразу открываем документ и запускаем AI-разбор — ради этого и загружали
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DocumentScreen(documentId: uploaded.document.id, autoAnalyze: true),
    ));
  }

  void _open(MedicalDocument document) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentScreen(documentId: document.id)));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final documents = _documents;

    Widget body;
    if (documents == null && _loading) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
    } else if (documents == null) {
      body = _Message(
        icon: Icons.cloud_off_outlined,
        text: _error?.isNetwork ?? true ? s.networkError : _error!.message(s.unexpectedError),
        action: AppButton(label: s.retry, arrow: false, expand: false, onPressed: _load),
      );
    } else if (documents.isEmpty) {
      body = _Message(
        icon: Icons.description_outlined,
        title: s.documentsEmptyTitle,
        text: s.documentsEmptyText,
        action: AppButton(label: s.uploadReport, tone: ButtonTone.dark, onPressed: _upload),
      );
    } else {
      body = RefreshIndicator(
        color: AppColors.accentGreen,
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: documents.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _DocumentCard(document: documents[i], onTap: () => _open(documents[i])),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.navDocuments)),
      body: body,
      floatingActionButton: documents != null && documents.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _upload,
              backgroundColor: AppColors.bgDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(s.uploadReport, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            )
          : null,
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.document, required this.onTap});

  final MedicalDocument document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final date = document.uploadDate;
    return Material(
      color: AppColors.bgCard,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.bgMint, borderRadius: BorderRadius.circular(12)),
                child: Icon(document.isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                    color: AppColors.bgDark),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(document.originalFileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (date != null) formatDate(date),
                        document.resultsCount > 0
                            ? s.resultsSummary(document.resultsCount, document.abnormalCount)
                            : s.notAnalyzedYet,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: document.abnormalCount > 0 ? AppColors.abnormal : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              DocumentStatusChip(status: document.status),
            ],
          ),
        ),
      ),
    );
  }
}

class DocumentStatusChip extends StatelessWidget {
  const DocumentStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (bg, fg) = switch (status) {
      DocumentStatus.completed => (AppColors.accentMint, AppColors.accentMintText),
      DocumentStatus.error => (AppColors.criticalBg, AppColors.critical),
      _ => (AppColors.bgSecondary, AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(s.statusLabel(status), style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.title, this.action});

  final IconData icon;
  final String? title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: AppColors.bgMint, shape: BoxShape.circle),
                child: Icon(icon, color: AppColors.accentGreen, size: 32),
              ),
              const SizedBox(height: 20),
              if (title != null) ...[
                Text(title!, textAlign: TextAlign.center, style: AppTheme.serif(30)),
                const SizedBox(height: 10),
              ],
              Text(text,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
              if (action != null) ...[const SizedBox(height: 24), action!],
            ],
          ),
        ),
      );
}
