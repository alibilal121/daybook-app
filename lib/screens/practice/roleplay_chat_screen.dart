import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import 'package:daybook_app/widgets/db/db.dart';

/// Roleplay chat — matches backend at /practice/roleplay/sessions/*
class RoleplayChatScreen extends StatefulWidget {
  const RoleplayChatScreen({super.key});
  @override
  State<RoleplayChatScreen> createState() => _RoleplayChatScreenState();
}

class _RoleplayChatScreenState extends State<RoleplayChatScreen> {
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
        _error = context.t('auto.missing_scenario_id');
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
      String msg = context.t('auto.could_not_start_session');
      if (code == 403 && body is Map) {
        msg = (body['message'] ?? context.t('auto.access_denied')).toString();
      } else if (code == 429 && body is Map) {
        msg = (body['message'] ?? context.t('auto.daily_limit_reached'))
            .toString();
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
      _snack(context.t('auto.session_limit_reached_tap_finish_2'));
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
          content: context.t('auto.n_failed_to_send_try_again'),
        ));
        _busy = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _finish() async {
    if (_sessionId == null || _finishing) return;
    if (_messageCount < 2) {
      _snack(context.t('auto.say_a_few_things_before_finishing'));
      return;
    }
    final c = DbColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('auto.finish_session')),
        content: Text(
          context.t(
              'auto.you_will_claim_your_xp_reward_now_you_can_start_another_sess'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.t('auto.keep_chatting')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.t('practice.finish')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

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
      _snack(context.t('auto.could_not_finish_try_again'));
    }
  }

  void _showRewardSheet(Map<String, dynamic> data) {
    final c = DbColors.of(context);
    final xp = (data['xpEarned'] as num?)?.toInt() ?? 0;
    final tier =
        (data['tierName'] ?? context.t('dashboard.complete')).toString();
    final msgs = (data['messageCount'] as num?)?.toInt() ?? _messageCount;
    final next = data['nextTier'];

    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DbSpace.x6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: Text('🎉', style: TextStyle(fontSize: 56))),
              const SizedBox(height: DbSpace.x2),
              Center(
                child: Text(context.t('auto.session_complete'),
                    style:
                        DbType.titleLg.copyWith(color: c.text, fontSize: 20)),
              ),
              const SizedBox(height: DbSpace.x5),
              Container(
                padding: const EdgeInsets.all(DbSpace.x4 + 2),
                decoration: BoxDecoration(
                  color: c.primarySubtle,
                  borderRadius: DbRadius.rLg,
                  border: Border.all(color: c.primary.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(LucideIcons.star, color: c.warning, size: 22),
                        const SizedBox(width: DbSpace.x2),
                        Text(
                          context.t('ui.xp', {'v0': (xp).toString()}),
                          style: DbType.display
                              .copyWith(color: c.primary, fontSize: 26),
                        ),
                      ],
                    ),
                    const SizedBox(height: DbSpace.x1 + 2),
                    Text(
                      context.t('ui.messages', {'v0': (tier).toString(), 'v1': (msgs).toString()}),
                      style: DbType.caption.copyWith(color: c.primary),
                    ),
                  ],
                ),
              ),
              if (next is Map) ...[
                const SizedBox(height: DbSpace.x3 + 2),
                Container(
                  padding: const EdgeInsets.all(DbSpace.x3 + 2),
                  decoration: BoxDecoration(
                    color: c.bg,
                    borderRadius: DbRadius.rMd,
                    border: Border.all(color: c.border),
                  ),
                  child: Row(
                    children: [
                      EryduBadgeIcon((next['icon'] ?? '⭐').toString(),
                          size: 22),
                      const SizedBox(width: DbSpace.x2 + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('ui.next', {'v0': (next['tierName'] ?? '').toString()}),
                              style: DbType.title
                                  .copyWith(color: c.text, fontSize: 13),
                            ),
                            Text(
                              context.t('ui.messages_xp', {'v0': (next['minMessages']).toString(), 'v1': (next['xpReward']).toString()}),
                              style: DbType.caption
                                  .copyWith(color: c.textMuted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: DbSpace.x5),
              DbButton(
                label: context.t('common.done'),
                expand: true,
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
    final c = DbColors.of(context);
    final title = (_scenario['title'] ??
            (ModalRoute.of(context)?.settings.arguments is Map
                ? (ModalRoute.of(context)!.settings.arguments as Map)['title']
                : null) ??
            context.t('practice.roleplay'))
        .toString();
    final charName =
        (_scenario['characterName'] ?? context.t('adv.character')).toString();
    final charAvatar = (_scenario['characterAvatar'] ?? '🎭').toString();
    final setting = (_scenario['settingDescription'] ?? '').toString();

    final remaining = (maxMessages - _messageCount).clamp(0, maxMessages);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: c.primarySubtle, borderRadius: DbRadius.rMd),
              alignment: Alignment.center,
              child: Text(charAvatar, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: DbSpace.x2 + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    charName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.title.copyWith(color: c.text),
                  ),
                  if (title.isNotEmpty)
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.label
                          .copyWith(color: c.textMuted, fontSize: 11.5),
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
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(c.primary),
                      ),
                    )
                  : const Icon(LucideIcons.flag, size: 16),
              label: Text(context.t('practice.finish')),
              style: TextButton.styleFrom(foregroundColor: c.primary),
            ),
          const SizedBox(width: DbSpace.x1),
        ],
      ),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 5, showAvatar: false),
              )
            : _error != null
                ? _ErrorView(
                    key: const ValueKey('error'),
                    message: _error!,
                    onBack: () => Navigator.pop(context))
                : Column(
                    key: const ValueKey('loaded'),
                    children: [
                      if (setting.isNotEmpty) _SettingBar(text: setting),
                      Expanded(
                        child: ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(
                              DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x2),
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
                        enabled: !_busy &&
                            !_completed &&
                            _messageCount < maxMessages,
                        remaining: remaining,
                        onSend: _send,
                      ),
                    ],
                  ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════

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
    final c = DbColors.of(context);
    final isUser = msg.role == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: DbSpace.x1),
        padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x3 + 2, vertical: DbSpace.x2 + 2),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isUser ? c.primary : c.surfaceAlt,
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
              style:
                  DbType.body.copyWith(color: isUser ? Colors.white : c.text),
            ),
            if (msg.hint != null && msg.hint!.isNotEmpty) ...[
              const SizedBox(height: DbSpace.x1 + 2),
              Text(
                '💡 ${msg.hint}',
                style: DbType.label.copyWith(
                  fontStyle: FontStyle.italic,
                  fontSize: 11,
                  color: isUser
                      ? Colors.white.withValues(alpha: 0.85)
                      : c.textMuted,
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
    final c = DbColors.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: DbSpace.x1),
        padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x4, vertical: DbSpace.x3),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: SizedBox(
          width: 32,
          height: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _Dot(delay: 0, color: c.textMuted),
              _Dot(delay: 150, color: c.textMuted),
              _Dot(delay: 300, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  const _Dot({required this.delay, required this.color});
  final int delay;
  final Color color;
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
            decoration:
                BoxDecoration(color: widget.color, shape: BoxShape.circle),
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
    final c = DbColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          DbSpace.x4, DbSpace.x2 + 2, DbSpace.x4, DbSpace.x2 + 2),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.mapPin, size: 14, color: c.textMuted),
          const SizedBox(width: DbSpace.x1 + 2),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  DbType.caption.copyWith(color: c.textMuted, fontSize: 11.5),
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
    final c = DbColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      padding: const EdgeInsets.fromLTRB(
          DbSpace.x3, DbSpace.x2, DbSpace.x3, DbSpace.x3),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (remaining <= 6)
              Padding(
                padding: const EdgeInsets.only(bottom: DbSpace.x1 + 2),
                child: Text(
                  remaining > 0
                      ? context.t('ui.messages_left', {'v0': (remaining).toString()})
                      : context.t('auto.session_limit_reached_tap_finish'),
                  style: DbType.label.copyWith(
                    color: remaining > 0 ? c.textMuted : c.warning,
                    fontSize: 11,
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
                      hintText: enabled
                          ? context.t('auto.type_your_reply')
                          : context.t('auto.session_paused'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: DbSpace.x4,
                        vertical: DbSpace.x3,
                      ),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide(color: c.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: DbSpace.x2),
                Material(
                  color: enabled ? c.primary : c.borderStrong,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: enabled ? onSend : null,
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child:
                          Icon(LucideIcons.send, color: Colors.white, size: 20),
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
  const _ErrorView({super.key, required this.message, required this.onBack});
  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return DbEmptyState(
      icon: LucideIcons.lock,
      title: context.t('auto.cannot_start_session'),
      body: message,
      actionLabel: context.t('auto.back_to_scenarios'),
      onAction: onBack,
    );
  }
}
