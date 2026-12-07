import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../state/records_notifier.dart';
import '../theme.dart';

enum _Source { camera, gallery, pdf }

const _maxBytes = 10 * 1024 * 1024; // лимит сервера

/// Выбор источника → файл → загрузка с индикатором. Возвращает загруженный документ или null (отмена / ошибка).
Future<DocumentDetails?> pickAndUploadDocument(BuildContext context) async {
  final s = S.read(context);
  final api = context.read<ApiClient>();
  final auth = context.read<AuthController>();
  final records = context.read<RecordsNotifier>();
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);

  final source = await showModalBottomSheet<_Source>(
    context: context,
    backgroundColor: AppColors.bgPrimary,
    showDragHandle: true,
    // По умолчанию лист не выше 9/16 экрана — на маленьких телефонах содержимое не влезало
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.uploadTitle, style: AppTheme.serif(28)),
            const SizedBox(height: 4),
            Text(s.uploadLimits, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            _SourceTile(icon: Icons.photo_camera_outlined, label: s.takePhoto, value: _Source.camera),
            _SourceTile(icon: Icons.photo_library_outlined, label: s.chooseFromGallery, value: _Source.gallery),
            _SourceTile(icon: Icons.picture_as_pdf_outlined, label: s.choosePdf, value: _Source.pdf),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.bgMint, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.accentMintText),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(s.photoTips,
                        style: GoogleFonts.inter(fontSize: 13, height: 1.45, color: AppColors.accentMintText)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null) return null;

  // 1. Получаем файл
  String? path;
  String? name;
  try {
    if (source == _Source.pdf) {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
      final file = result?.files.single;
      path = file?.path;
      name = file?.name;
    } else {
      // Сжимаем фото: так файл точно меньше 10 МБ, а текст остаётся читаемым
      final image = await ImagePicker().pickImage(
        source: source == _Source.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 85,
      );
      if (image != null) {
        path = image.path;
        name = source == _Source.camera ? _photoName(image.name) : image.name;
      }
    }
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(s.unexpectedError)));
    return null;
  }
  if (path == null || name == null) return null;

  if (await File(path).length() > _maxBytes) {
    messenger.showSnackBar(SnackBar(content: Text(s.fileTooLarge)));
    return null;
  }

  // 2. Загружаем — модальный индикатор, чтобы не нажать что-то ещё
  final progress = ValueNotifier<double?>(null);
  showDialog<void>(
    context: navigator.context,
    barrierDismissible: false,
    builder: (_) => PopScope(canPop: false, child: _UploadDialog(progress: progress, label: s.uploading)),
  );

  try {
    var user = auth.user;
    user ??= await api.me();
    final document = await api.uploadDocument(
      user.id,
      path,
      name,
      onProgress: (sent, total) => progress.value = total > 0 ? sent / total : null,
    );
    navigator.pop(); // закрыть индикатор
    records.changed();
    return document;
  } on ApiException catch (e) {
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(e.isNetwork ? s.networkError : e.message(s.unexpectedError))));
    return null;
  } catch (_) {
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(s.unexpectedError)));
    return null;
  }
}

/// Фото с камеры называются «scaled_12345.jpg» — переименуем, чтобы в списке было понятно.
String _photoName(String original) {
  final dot = original.lastIndexOf('.');
  final ext = dot >= 0 ? original.substring(dot) : '.jpg';
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return 'lab-photo-${now.year}-${two(now.month)}-${two(now.day)}_${two(now.hour)}${two(now.minute)}$ext';
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final _Source value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).pop(value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  Icon(icon, color: AppColors.accentGreen),
                  const SizedBox(width: 14),
                  Expanded(child: Text(label, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500))),
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        ),
      );
}

class _UploadDialog extends StatelessWidget {
  const _UploadDialog({required this.progress, required this.label});

  final ValueNotifier<double?> progress;
  final String label;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: AppColors.bgPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<double?>(
                valueListenable: progress,
                builder: (_, value, __) => LinearProgressIndicator(
                  value: value,
                  color: AppColors.accentGreen,
                  backgroundColor: AppColors.borderLight,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 16),
              Text(label, style: GoogleFonts.inter(fontSize: 15)),
            ],
          ),
        ),
      );
}
