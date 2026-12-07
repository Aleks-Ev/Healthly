import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/auth_controller.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/form_widgets.dart';
import '../widgets/logo.dart';
import '../widgets/simple_markdown.dart';

const _maxLength = 2000; // лимит сервера

/// Вкладка «Healthly AI»: чат о здоровье и о платформе.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ApiClient _api = context.read<ApiClient>();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  List<ChatMessage>? _messages;
  ApiException? _loadError;
  bool _sending = false;
  bool _isMock = false;
  String? _sendError;

  @override
  void initState() {
    super.initState();
    _load();
    _input.addListener(() => setState(() {})); // кнопка «Отправить» и счётчик символов
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final history = await _api.chatHistory();
      if (mounted) setState(() => _messages = history.messages);
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _send([String? preset]) async {
    final s = S.read(context);
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || text.length > _maxLength || _sending) return;

    // Сразу показываем своё сообщение и «думает…»; при ошибке вернём текст в поле
    final pending = ChatMessage(id: -1, role: 'user', content: text, createdAt: DateTime.now());
    setState(() {
      _messages = [...?_messages, pending];
      _sending = true;
      _sendError = null;
    });
    _input.clear();
    _scrollToBottom();

    try {
      final reply = await _api.sendChatMessage(text);
      if (!mounted) return;
      setState(() {
        _messages = [
          ..._messages!.where((m) => !identical(m, pending)),
          reply.userMessage,
          reply.assistantMessage,
        ];
        _isMock = reply.isMock;
      });
      _scrollToBottom();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 404) {
        // Аккаунта больше нет — выходим (MOBILE_HANDOFF.md)
        unawaited(context.read<AuthController>().logout());
        return;
      }
      setState(() {
        _messages = _messages!.where((m) => !identical(m, pending)).toList();
        // 503 — ничего не сохранено: оставляем текст, чтобы отправить ещё раз
        if (_input.text.isEmpty) _input.text = text;
        _sendError = e.isNetwork
            ? s.networkError
            : e.statusCode == 503
                ? s.aiUnavailable
                : e.message(s.unexpectedError); // 429 — сервер пишет, сколько подождать
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _clear() async {
    final s = S.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgPrimary,
        title: Text(s.chatClearTitle, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 18)),
        content: Text(s.chatClearText, style: GoogleFonts.inter(fontSize: 14, height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s.cancel)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.chatClear, style: const TextStyle(color: AppColors.critical)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.clearChat();
      if (mounted) setState(() => _messages = []);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.isNetwork ? s.networkError : e.message(s.unexpectedError))));
    }
  }

  /// Список перевёрнут (reverse: true), поэтому «низ» — это позиция 0.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final messages = _messages;

    Widget body;
    if (messages == null && _loadError == null) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
    } else if (messages == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _loadError!.isNetwork ? s.networkError : _loadError!.message(s.unexpectedError),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              AppButton(label: s.retry, arrow: false, expand: false, onPressed: _load),
            ],
          ),
        ),
      );
    } else if (messages.isEmpty && !_sending) {
      body = _Welcome(onSuggestion: _send);
    } else {
      // Новые снизу: переворачиваем список, тогда клавиатура и новые сообщения не сбивают прокрутку
      final items = messages.reversed.toList();
      body = ListView.builder(
        controller: _scroll,
        reverse: true,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        itemCount: items.length + (_sending ? 1 : 0),
        itemBuilder: (_, i) {
          if (_sending && i == 0) return const _ThinkingBubble();
          final message = items[_sending ? i - 1 : i];
          return _Bubble(message: message, disclaimer: s.chatDisclaimer);
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const HealthlyMark(size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.navChat),
                  if (_isMock)
                    Text(s.demoMode,
                        style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (messages != null && messages.isNotEmpty)
            IconButton(
              tooltip: s.chatClear,
              onPressed: _sending ? null : _clear,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: body),
          if (_sendError != null)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: ErrorBanner(_sendError!)),
          if (messages != null) _InputBar(controller: _input, sending: _sending, onSend: () => _send()),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onSuggestion});

  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        const Center(child: HealthlyMark(size: 56)),
        const SizedBox(height: 18),
        Text(s.chatWelcomeTitle, textAlign: TextAlign.center, style: AppTheme.serif(32)),
        const SizedBox(height: 10),
        Text(s.chatWelcomeText,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
        const SizedBox(height: 22),
        for (final suggestion in s.chatSuggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSuggestion(suggestion),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(suggestion, style: GoogleFonts.inter(fontSize: 14))),
                      const Icon(Icons.north_east, size: 16, color: AppColors.accentGreen),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.local_hospital_outlined, size: 16, color: AppColors.critical),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.chatEmergency,
                  style: GoogleFonts.inter(fontSize: 12.5, height: 1.45, color: AppColors.textSecondary)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.disclaimer});

  final ChatMessage message;
  final String disclaimer;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final isUser = message.isUser;
    final maxWidth = MediaQuery.of(context).size.width * 0.82;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onLongPress: () {
                  Clipboard.setData(ClipboardData(text: message.content));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.copied)));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.bgDark : AppColors.bgCard,
                    border: isUser ? null : Border.all(color: AppColors.borderLight),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                  ),
                  child: isUser
                      ? Text(message.content,
                          style: GoogleFonts.inter(fontSize: 14.5, height: 1.45, color: Colors.white))
                      : SimpleMarkdown(message.content, color: AppColors.textPrimary),
                ),
              ),
              // Дисклеймер под каждым ответом — обязательное требование (MOBILE_HANDOFF.md)
              if (!isUser)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
                  child: Text(disclaimer,
                      style: GoogleFonts.inter(fontSize: 10.5, height: 1.4, color: AppColors.textMuted)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Healthly AI is thinking…» с тремя пульсирующими точками.
class _ThinkingBubble extends StatefulWidget {
  const _ThinkingBubble();

  @override
  State<_ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<_ThinkingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bgMint,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (_, __) => Row(
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.bgDark.withValues(alpha: _dotOpacity(i)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(s.chatThinking, style: GoogleFonts.inter(fontSize: 13.5, color: AppColors.accentMintText)),
          ],
        ),
      ),
    );
  }

  double _dotOpacity(int i) {
    final t = (_controller.value * 3 - i) % 3; // каждая точка «вспыхивает» по очереди
    return t < 1 ? 0.35 + 0.65 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0).toDouble() : 0.35;
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.sending, required this.onSend});

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final length = controller.text.trim().length;
    final tooLong = controller.text.length > _maxLength;
    final canSend = length > 0 && !tooLong && !sending;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgCard,
        border: Border(top: BorderSide(color: AppColors.borderLight)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (tooLong)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4),
                child: Text(s.chatTooLong, style: GoogleFonts.inter(fontSize: 12, color: AppColors.critical)),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    style: GoogleFonts.inter(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: s.chatPlaceholder,
                      fillColor: AppColors.bgPrimary,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(color: AppColors.accentGreen),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: s.chatSend,
                  onPressed: canSend ? onSend : null,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.bgDark,
                    disabledBackgroundColor: AppColors.accentSoft,
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    fixedSize: const Size(46, 46),
                  ),
                  icon: sending
                      ? const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.arrow_upward),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
