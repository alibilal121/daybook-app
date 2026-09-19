import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

/// Roleplay chat — matches backend at /practice/roleplay/sessions/*
class RoleplayChatScreen extends StatefulWidget {
  const RoleplayChatScreen({super.key});
  @override
  State<RoleplayChatScreen> createState() => _RoleplayChatScreenState();
}

class _RoleplayChatScreenState extends State<RoleplayChatScreen> {
  static const paper = Color(0xFFFAFAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryBg = Color(0xFFECFDF5);
  static const primaryInk = Color(0xFF064E3B);
  static const aiBubble = Color(0xFFF4F4F5);

  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  bool _loading = true;
  bool _busy = false;
  bool _finishing = false;
  String? _error;
  int? _sessionId;
  int _messageCount = 1; // starts at 1 (the AI greeting)
  bool _completed = false;

  Map<String, dynamic> _scenario = {};
  final List<_Msg> _messages = [];

  static const int maxMessages = 20;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final args = ModalRoute.of(context)?.settings.arguments;
    final map =
        args is Map ? Map<String, dynamic>.from(args) : <String, dynamic>{};
    final scenarioId = map['scenarioId'];

    if (scenarioId == null) {
      setState(() {
        _loading = false;
        _error = 'Missing scenario id';
      });
      return;
    }

    try {
      final api = context.read<ApiClient>();
      final r = await api.post(
        '/practice/roleplay/scenarios/$scenarioId/start',
      );
      final data = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};

      final scenario = data['scenario'] is Map
          ? Map<String, dynamic>.from(data['scenario'] as Map)
          : <String, dynamic>{};

      final msgs = <_Msg>[];
      final rawMsgs = data['messages'];
      if (rawMsgs is List) {
        for (final m in rawMsgs) {
          if (m is Map) {
            msgs.add(_Msg(
              role: (m['role'] ?? 'assistant').toString(),
              content: (m['content'] ?? '').toString(),
              hint: m['hint']?.toString(),
            ));
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _sessionId = (data['sessionId'] as num?)?.toInt();
        _scenario = scenario;
        _messages
          ..clear()
          ..addAll(msgs);
        _loading = false;
        _messageCount = msgs.length.clamp(1, 100);
      });
      _scrollToBottom();
    } catch (e) {
      // Try to extract a useful error (Dio-style response)
      final resp = (e as dynamic).response;
      final code = resp?.statusCode;
      final body = resp?.data;
      String msg = 'Could not start session';
      if (code == 403 && body is Map) {
        msg = (body['message'] ?? 'Access denied').toString();
      } else if (code == 429 && body is Map) {
        msg = (body['message'] ?? 'Daily limit reached').toString();
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = msg;
      });
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _busy || _sessionId == null) return;
    if (_messageCount >= maxMessages) {
      _snack('Session limit reached. Tap Finish.');
      return;
    }

    _msgCtrl.clear();
    setState(() {
      _busy = true;
      _messages.add(_Msg(role: 'user', content: text));
    });
    _scrollToBottom();

    try {
      final api = context.read<ApiClient>();
      final r = await api.post(
        '/practice/roleplay/sessions/$_sessionId/message',
        data: {'message': text},
      );
      final data = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};
      final reply = (data['content'] ?? '').toString();
      if (!mounted) return;
      setState(() {
        _messages.add(_Msg(role: 'assistant', content: reply));
        _messageCount += 2;
        _busy = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_Msg(
          role: 'assistant',
          content: '（发送失败，请重试）\n(Failed to send — try again.)',
        ));
        _busy = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _finish() async {
    if (_sessionId == null || _finishing) return;
    if (_messageCount < 2) {
      _snack('Say a few things before finishing.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        title: const Text(
          'Finish session?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'You will claim your XP reward now. You can start another session later.',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep chatting'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Finish'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _finishing = true);
    try {
      final api = context.read<ApiClient>();
      final r = await api.post(
        '/practice/roleplay/sessions/$_sessionId/complete',
      );
      final data = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _finishing = false;
        _completed = true;
      });
      _showRewardSheet(data);
    } catch (e) {
      if (!mounted) return;
      if (mounted) setState(() => _finishing = false);
      _snack('Could not finish — try again');
    }
  }

  void _showRewardSheet(Map<String, dynamic> data) {
    final xp = (data['xpEarned'] as num?)?.toInt() ?? 0;
    final tier = (data['tierName'] ?? 'Complete').toString();
    final msgs = (data['messageCount'] as num?)?.toInt() ?? _messageCount;
    final next = data['nextTier'];

    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: Text('🎉', style: TextStyle(fontSize: 56)),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Session complete!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: primaryBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: primary.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          '+$xp XP',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: primaryInk,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$tier · $msgs messages',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
              if (next is Map) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: line),
                  ),
                  child: Row(
                    children: [
                      Text(
                        (next['icon'] ?? '⭐').toString(),
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Next: ${next['tierName'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                            Text(
                              '${next['minMessages']} messages · +${next['xpReward']} XP',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: slate,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (_sessionId != null) {
                    Navigator.pushReplacementNamed(
                      context,
                      '/practice/roleplay/summary',
                      arguments: {
                        'sessionId': _sessionId,
                        'xpEarned': xp,
                        'tierName': tier,
                        'messageCount': msgs,
                        'scenario': _scenario,
                      },
                    );
                  } else {
                    Navigator.pop(context);
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final title = (_scenario['title'] ??
            (ModalRoute.of(context)?.settings.arguments is Map
                ? (ModalRoute.of(context)!.settings.arguments as Map)['title']
                : null) ??
            'Roleplay')
        .toString();
    final charName = (_scenario['characterName'] ?? 'Character').toString();
    final charAvatar = (_scenario['characterAvatar'] ?? '🎭').toString();
    final setting = (_scenario['settingDescription'] ?? '').toString();

    final remaining = (maxMessages - _messageCount).clamp(0, maxMessages);

    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: primaryBg,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(charAvatar, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    charName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: ink,
                    ),
                  ),
                  if (title.isNotEmpty)
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: slate,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (!_completed)
            TextButton.icon(
              onPressed: _finishing ? null : _finish,
              icon: _finishing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.flag_outlined, size: 16),
              label: const Text('Finish'),
              style: TextButton.styleFrom(
                foregroundColor: primary,
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(width: 4),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: _HairLine(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(
                  message: _error!, onBack: () => Navigator.pop(context))
              : Column(
                  children: [
                    if (setting.isNotEmpty) _SettingBar(text: setting),
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount: _messages.length + (_busy ? 1 : 0),
                        itemBuilder: (ctx, i) {
                          if (i >= _messages.length) {
                            return const _TypingBubble();
                          }
                          return _MessageBubble(msg: _messages[i]);
                        },
                      ),
                    ),
                    _Composer(
                      controller: _msgCtrl,
                      enabled:
                          !_busy && !_completed && _messageCount < maxMessages,
                      remaining: remaining,
                      onSend: _send,
                    ),
                  ],
                ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════

class _HairLine extends StatelessWidget {
  const _HairLine();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: _RoleplayChatScreenState.line);
}

class _Msg {
  _Msg({required this.role, required this.content, this.hint});
  final String role;
  final String content;
  final String? hint;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.msg});
  final _Msg msg;

  @override
  Widget build(BuildContext context) {
    final isUser = msg.role == 'user';
    const aiBg = _RoleplayChatScreenState.aiBubble;
    const userBg = _RoleplayChatScreenState.primary;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isUser ? userBg : aiBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.content,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: isUser ? Colors.white : _RoleplayChatScreenState.ink,
              ),
            ),
            if (msg.hint != null && msg.hint!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '💡 ${msg.hint}',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  fontStyle: FontStyle.italic,
                  color: isUser
                      ? Colors.white.withValues(alpha: 0.85)
                      : _RoleplayChatScreenState.slate,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _RoleplayChatScreenState.aiBubble,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: const SizedBox(
          width: 32,
          height: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _Dot(delay: 0),
              _Dot(delay: 150),
              _Dot(delay: 300),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  const _Dot({required this.delay});
  final int delay;
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = (_c.value + widget.delay / 900.0) % 1.0;
        final scale = 0.6 + 0.4 * (0.5 + 0.5 * (1 - (2 * (t - 0.5)).abs()));
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: _RoleplayChatScreenState.slate,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}

class _SettingBar extends StatelessWidget {
  const _SettingBar({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: _RoleplayChatScreenState.surface,
        border: Border(
          bottom: BorderSide(color: _RoleplayChatScreenState.line),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 14,
            color: _RoleplayChatScreenState.slate,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.3,
                color: _RoleplayChatScreenState.slate,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.enabled,
    required this.remaining,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool enabled;
  final int remaining;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    const surface = _RoleplayChatScreenState.surface;
    const paper = _RoleplayChatScreenState.paper;
    const line = _RoleplayChatScreenState.line;
    const slate = _RoleplayChatScreenState.slate;
    const primary = _RoleplayChatScreenState.primary;

    return Container(
      decoration: const BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: _RoleplayChatScreenState.line)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (remaining <= 6)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  remaining > 0
                      ? '$remaining messages left'
                      : 'Session limit reached — tap Finish',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: remaining > 0 ? slate : Colors.orange.shade700,
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: enabled,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) {
                      if (enabled) onSend();
                    },
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(500),
                    ],
                    decoration: InputDecoration(
                      hintText:
                          enabled ? 'Type your reply...' : 'Session paused',
                      filled: true,
                      fillColor: paper,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(color: line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(color: line),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: enabled ? primary : line,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: enabled ? onSend : null,
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.send, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onBack});
  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔒', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            const Text(
              'Cannot start session',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: _RoleplayChatScreenState.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: _RoleplayChatScreenState.slate,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: onBack,
              child: const Text('Back to scenarios'),
            ),
          ],
        ),
      ),
    );
  }
}
