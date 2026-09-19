import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

class RoleplaySummaryScreen extends StatefulWidget {
  const RoleplaySummaryScreen({super.key});
  @override
  State<RoleplaySummaryScreen> createState() => _RoleplaySummaryScreenState();
}

class _RoleplaySummaryScreenState extends State<RoleplaySummaryScreen> {
  static const paper = Color(0xFFFAFAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryBg = Color(0xFFECFDF5);
  static const primaryInk = Color(0xFF064E3B);
  static const aiBubble = Color(0xFFF4F4F5);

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
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        titleSpacing: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Session summary',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: ink,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: _close,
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
              ? _ErrorView(message: _error!)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
                  children: [
                    _HeroCard(
                      xpEarned: _xpEarned,
                      tierName: _tierName,
                      messageCount: _messageCount,
                      scenario: _scenario,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'TRANSCRIPT',
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w600,
                        color: slate,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_messages.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'No messages to show',
                            style: TextStyle(fontSize: 13, color: slate),
                          ),
                        ),
                      )
                    else
                      ..._messages.map((m) => _TranscriptBubble(msg: m)),
                  ],
                ),
      bottomNavigationBar: _loading || _error != null
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: line)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Try again'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ink,
                          side: const BorderSide(color: line),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _close,
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Done'),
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
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _HairLine extends StatelessWidget {
  const _HairLine();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: _RoleplaySummaryScreenState.line);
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
    final charName = (scenario['characterName'] ?? '').toString();
    final charAvatar = (scenario['characterAvatar'] ?? '🎭').toString();
    final title = (scenario['title'] ?? 'Roleplay').toString();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _RoleplaySummaryScreenState.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _RoleplaySummaryScreenState.line),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: _RoleplaySummaryScreenState.primaryBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(charAvatar, style: const TextStyle(fontSize: 30)),
          ),
          const SizedBox(height: 12),
          if (charName.isNotEmpty)
            Text(
              charName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _RoleplaySummaryScreenState.ink,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: _RoleplaySummaryScreenState.slate,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  icon: Icons.star,
                  iconColor: Colors.amber,
                  label: 'XP EARNED',
                  value: '+$xpEarned',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  icon: Icons.forum_outlined,
                  iconColor: _RoleplaySummaryScreenState.primary,
                  label: 'MESSAGES',
                  value: '$messageCount',
                ),
              ),
            ],
          ),
          if (tierName != null && tierName!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _RoleplaySummaryScreenState.primaryBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                tierName!,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: _RoleplaySummaryScreenState.primaryInk,
                ),
              ),
            ),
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
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _RoleplaySummaryScreenState.paper,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                  color: _RoleplaySummaryScreenState.slate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: _RoleplaySummaryScreenState.ink,
            ),
          ),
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
    final isUser = msg.role == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? _RoleplaySummaryScreenState.primary
              : _RoleplaySummaryScreenState.aiBubble,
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
                fontSize: 13.5,
                height: 1.4,
                color: isUser ? Colors.white : _RoleplaySummaryScreenState.ink,
              ),
            ),
            if (msg.hint != null && msg.hint!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '💡 ${msg.hint}',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.3,
                  fontStyle: FontStyle.italic,
                  color: isUser
                      ? Colors.white.withValues(alpha: 0.85)
                      : _RoleplaySummaryScreenState.slate,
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
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('😕', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _RoleplaySummaryScreenState.slate,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
