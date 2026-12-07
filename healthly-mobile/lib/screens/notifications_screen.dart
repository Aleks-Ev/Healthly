import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/notifications_controller.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/buttons.dart';
import 'care_screen.dart';

/// Уведомления: последние 50, новые сверху. Сейчас все они про врачей и лаборатории — по нажатию открываем Care team.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final ApiClient _api = context.read<ApiClient>();
  late final NotificationsController _counter = context.read<NotificationsController>();

  List<AppNotification>? _items;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final items = await _api.notifications();
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _open(AppNotification n) async {
    final navigator = Navigator.of(context);
    if (!n.isRead) {
      try {
        await _api.markNotificationRead(n.id);
        _counter.refresh();
        await _load();
      } on ApiException catch (_) {}
    }
    // Ссылки сайта (/care…) — в приложении это экран Care team
    if (n.link.startsWith('/care') || n.careConnectionId != null) {
      await navigator.push(MaterialPageRoute<void>(builder: (_) => const CareScreen()));
    }
  }

  Future<void> _markAll() async {
    try {
      await _api.markAllNotificationsRead();
      _counter.refresh();
      await _load();
    } on ApiException catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final items = _items;

    Widget body;
    if (items == null && _error == null) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
    } else if (items == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!.isNetwork ? s.networkError : _error!.message(s.unexpectedError),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              AppButton(label: s.retry, arrow: false, expand: false, onPressed: _load),
            ],
          ),
        ),
      );
    } else if (items.isEmpty) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: AppColors.bgMint, shape: BoxShape.circle),
              child: const Icon(Icons.notifications_none, color: AppColors.accentGreen, size: 32),
            ),
            const SizedBox(height: 16),
            Text(s.notificationsEmpty, style: GoogleFonts.inter(fontSize: 14.5, color: AppColors.textSecondary)),
          ],
        ),
      );
    } else {
      body = RefreshIndicator(
        color: AppColors.accentGreen,
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final n = items[i];
            return Material(
              color: n.isRead ? AppColors.bgPrimary : AppColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _open(n),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: AppColors.bgMint, borderRadius: BorderRadius.circular(11)),
                        child: Icon(_icon(n.type), size: 20, color: AppColors.bgDark),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.notificationTitle(n.type, n.actorName, n.title),
                              style: GoogleFonts.inter(
                                fontSize: 14.5,
                                fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                              ),
                            ),
                            if (n.body.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(n.body,
                                  style: GoogleFonts.inter(fontSize: 13, height: 1.45, color: AppColors.textSecondary)),
                            ],
                            if (n.createdAt != null) ...[
                              const SizedBox(height: 5),
                              Text(formatDate(n.createdAt!),
                                  style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.textMuted)),
                            ],
                          ],
                        ),
                      ),
                      if (!n.isRead)
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(top: 6, left: 8),
                          decoration: const BoxDecoration(color: AppColors.accentGreen, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(s.notificationsTitle),
        actions: [
          if (items != null && items.any((n) => !n.isRead))
            TextButton(
              onPressed: _markAll,
              child: Text(s.markAllRead, style: GoogleFonts.inter(color: AppColors.bgDark, fontWeight: FontWeight.w500)),
            ),
        ],
      ),
      body: body,
    );
  }

  static IconData _icon(String type) => switch (type) {
        'CareRequestAccepted' => Icons.how_to_reg_outlined,
        'CareRequestDeclined' => Icons.person_off_outlined,
        'CareSharingConfirmed' => Icons.verified_outlined,
        'CareConnectionEnded' => Icons.link_off,
        _ => Icons.notifications_none,
      };
}
