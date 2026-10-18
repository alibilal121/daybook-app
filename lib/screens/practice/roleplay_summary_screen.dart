import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

class RoleplaySummaryScreen extends StatefulWidget {
  const RoleplaySummaryScreen({super.key});
  @override
  State<RoleplaySummaryScreen> createState() => _RoleplaySummaryScreenState();
}

class _RoleplaySummaryScreenState extends State<RoleplaySummaryScreen> {
  bool _loading = true;
  String? _error;
  int? _sessionId;
  int _xpEarned = 0;
  String? _tierName;
  int _messageCount = 0;
  Map<String, dynamic> _scenario = {};
  List<_SumMsg> _messages = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  Future<void> _boot() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final args = ModalRoute.of(context)?.settings.arguments;
    final map =
        args is Map ? Map<String, dynamic>.from(args) : <String, dynamic>{};

    _sessionId = (map['sessionId'] as num?)?.toInt();
    _xpEarned = (map['xpEarned'] as num?)?.toInt() ?? 0;
    _tierName = map['tierName']?.toString();
    _messageCount = (map['messageCount'] as num?)?.toInt() ?? 0;

    if (map['scenario'] is Map) {
      _scenario = Map<String, dynamic>.from(map['scenario'] as Map);
    }

    if (_sessionId == null) {
      setState(() {
        _loading = false;
        _error = 'Missing session';
      });
      return;
    }

    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/practice/roleplay/sessions/$_sessionId');
      final data = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};

      final sc = data['scenario'] is Map
          ? Map<String, dynamic>.from(data['scenario'] as Map)
          : _scenario;

      final msgs = <_SumMsg>[];
      final raw = data['messages'];
      if (raw is List) {
        for (final m in raw) {
          if (m is Map) {
            msgs.add(_SumMsg(
              role: (m['role'] ?? 'assistant').toString(),
              content: (m['content'] ?? '').toString(),
              hint: m['hint']?.toString(),
            ));
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _scenario = sc;
        _messages = msgs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load session';
      });
    }
  }

  void _retry() {
    final scenarioId = _scenario['id'];
    if (scenarioId == null) {
      Navigator.pop(context);
      return;
    }
    Navigator.pushReplacementNamed(
      context,
      '/practice/roleplay/chat',
      arguments: {
        'scenarioId': scenarioId,
        'title': _scenario['title'],
        'characterName': _scenario['characterName'],
        'characterAvatar': _scenario['characterAvatar'],
        'settingDescription': _scenario['settingDescription'],
      },
    );
  }

  void _close() {
    Navigator.of(context).popUntil(
      (r) => r.settings.name == '/practice/roleplay' || r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(context.t('auto.session_summary')),
        actions: [
          IconButton(icon: const Icon(LucideIcons.x), tooltip: context.t('common.close'), onPressed: _close),
          const SizedBox(width: 4),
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
                child: DbListSkeleton(rows: 5),
              )
            : _error != null
                ? _ErrorView(
                    key: const ValueKey('error'),
                    message: _error!,
                    onRetry: _sessionId != null ? _boot : null,
                  )
                : ListView(
                    key: const ValueKey('loaded'),
                    padding: const EdgeInsets.fromLTRB(
                        DbSpace.x4, DbSpace.x5, DbSpace.x4, DbSpace.x16),
                    children: [
                      _HeroCard(
                        xpEarned: _xpEarned,
                        tierName: _tierName,
                        messageCount: _messageCount,
                        scenario: _scenario,
                      ),
                      const SizedBox(height: DbSpace.x6),
                      Text(context.t('ui.transcript').toUpperCase(), style: DbType.label.copyWith(color: c.textMuted)),
                      const SizedBox(height: DbSpace.x3),
                      if (_messages.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: DbSpace.x8),
                          child: Center(
                            child: Text(
                              context.t('ui.no_messages_to_show'),
                              style: DbType.caption.copyWith(color: c.textMuted),
                            ),
                          ),
                        )
                      else
                        ..._messages.map((m) => _TranscriptBubble(msg: m)),
                    ],
                  ),
      ),
      bottomNavigationBar: _loading || _error != null
          ? null
          : Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x3),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: DbButton(
                        label: context.t('practice.tryAgain'),
                        icon: LucideIcons.refreshCw,
                        variant: DbButtonVariant.secondary,
                        onPressed: _retry,
                      ),
                    ),
                    const SizedBox(width: DbSpace.x2 + 2),
                    Expanded(
                      child: DbButton(
                        label: context.t('common.done'),
                        icon: LucideIcons.check,
                        variant: DbButtonVariant.primary,
                        onPressed: _close,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SumMsg {
  _SumMsg({required this.role, required this.content, this.hint});
  final String role;
  final String content;
  final String? hint;
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.xpEarned,
    required this.tierName,
    required this.messageCount,
    required this.scenario,
  });
  final int xpEarned;
  final String? tierName;
  final int messageCount;
  final Map<String, dynamic> scenario;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final charName = (scenario['characterName'] ?? '').toString();
    final charAvatar = (scenario['characterAvatar'] ?? '🎭').toString();
    final title = (scenario['title'] ?? context.t('practice.roleplay')).toString();

    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: c.primarySubtle, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(charAvatar, style: const TextStyle(fontSize: 30)),
          ),
          const SizedBox(height: DbSpace.x3),
          if (charName.isNotEmpty)
            Text(charName, style: DbType.titleLg.copyWith(color: c.text)),
          const SizedBox(height: DbSpace.x1),
          Text(
            title,
            textAlign: TextAlign.center,
            style: DbType.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: DbSpace.x5),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  icon: LucideIcons.star,
                  iconColor: c.warning,
                  label: context.t('game.xpEarned').toUpperCase(),
                  value: '+$xpEarned',
                ),
              ),
              const SizedBox(width: DbSpace.x2 + 2),
              Expanded(
                child: _Metric(
                  icon: LucideIcons.messageSquare,
                  iconColor: c.primary,
                  label: context.t('game.messages').toUpperCase(),
                  value: '$messageCount',
                ),
              ),
            ],
          ),
          if (tierName != null && tierName!.isNotEmpty) ...[
            const SizedBox(height: DbSpace.x3),
            DbPill(label: tierName!, color: c.primary),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.all(DbSpace.x3),
      decoration: BoxDecoration(color: c.bg, borderRadius: DbRadius.rMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: DbSpace.x1),
              Text(label, style: DbType.label.copyWith(color: c.textMuted)),
            ],
          ),
          const SizedBox(height: DbSpace.x1),
          Text(value, style: DbType.titleLg.copyWith(color: c.text)),
        ],
      ),
    );
  }
}

class _TranscriptBubble extends StatelessWidget {
  const _TranscriptBubble({required this.msg});
  final _SumMsg msg;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isUser = msg.role == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: DbSpace.x1),
        padding: const EdgeInsets.symmetric(horizontal: DbSpace.x3 + 2, vertical: DbSpace.x2 + 2),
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
              style: DbType.body.copyWith(
                color: isUser ? Colors.white : c.text,
              ),
            ),
            if (msg.hint != null && msg.hint!.isNotEmpty) ...[
              const SizedBox(height: DbSpace.x1 + 2),
              Text(
                '💡 ${msg.hint}',
                style: DbType.label.copyWith(
                  fontStyle: FontStyle.italic,
                  fontSize: 10.5,
                  color: isUser ? Colors.white.withValues(alpha: 0.85) : c.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (onRetry != null) {
      return DbEmptyState(
        icon: LucideIcons.wifiOff,
        title: message,
        body: context.t('auto.check_your_connection_and_try_again'),
        actionLabel: context.t('common.retry'),
        onAction: onRetry,
      );
    }
    return DbEmptyState(
      icon: LucideIcons.alertCircle,
      title: message,
      actionLabel: context.t('common.back'),
      onAction: () => Navigator.of(context).popUntil((r) => r.isFirst),
    );
  }
}
