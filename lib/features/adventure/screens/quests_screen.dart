import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../../../widgets/db/db.dart';
import '../services/adventure_api.dart';
import '../widgets/adventure_scaffold.dart';
import '../widgets/adventure_app_bar.dart';

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});
  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  List<Map<String, dynamic>>? _quests;
  String? _error;
  String? _claimingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final q = await api.listQuests();
      if (mounted) {
        setState(() {
          _quests = q;
          _error = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      if (_quests == null) {
        // First load failed — show a full error state with retry.
        setState(() => _error = e.toString());
      } else {
        // Refresh failed — keep showing the previously loaded quests.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('auto.couldnt_refresh_showing_saved_data'))),
        );
      }
    }
  }

  Future<void> _claim(String id) async {
    setState(() => _claimingId = id);
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final r = await api.claimQuest(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('ui.xp_gems', {'v0': (r['reward_xp']).toString(), 'v1': (r['reward_gems']).toString()}))),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('ui.claim_failed'))),
      );
    } finally {
      if (mounted) setState(() => _claimingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final qs = _quests;

    if (_error != null && qs == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(title: Text(context.t('adv.quests'))),
        body: DbEmptyState(
          icon: LucideIcons.wifiOff,
          title: context.t('ui.couldn_t_load_quests'),
          body: _error,
          actionLabel: context.t('common.retry'),
          onAction: () {
            setState(() => _error = null);
            _load();
          },
        ),
      );
    }

    if (qs == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(title: Text(context.t('adv.quests'))),
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbListSkeleton(rows: 5),
        ),
      );
    }

    final ready = qs.where((q) => q['claimed'] != true && q['complete'] == true).toList();
    final active = qs.where((q) => q['claimed'] != true && q['complete'] != true).toList();
    final claimed = qs.where((q) => q['claimed'] == true).toList();

    return AdventureScaffold(
      appBar: AdventureAppBar(title: Text(context.t('adv.quests'))),
      body: qs.isEmpty
          ? DbEmptyState(
              icon: LucideIcons.scrollText,
              title: context.t('adv.noQuests'),
              body: context.t('auto.complete_lessons_and_explore_to_unlock_quests'),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(DbSpace.x4),
                children: [
                  if (ready.isNotEmpty) ...[
                    _sectionHeader(c, context.t('adv.readyToClaim').toUpperCase(), ready.length, highlight: true),
                    ...ready.map((q) => _QuestCard(
                      q: q,
                      highlight: true,
                      claiming: _claimingId == q['id'],
                      onClaim: () => _claim(q['id'] as String),
                    )),
                    const SizedBox(height: DbSpace.x6),
                  ],
                  if (active.isNotEmpty) ...[
                    _sectionHeader(c, context.t('adv.active').toUpperCase(), active.length),
                    ...active.map((q) => _QuestCard(q: q)),
                    const SizedBox(height: DbSpace.x6),
                  ],
                  if (claimed.isNotEmpty) ...[
                    _sectionHeader(c, context.t('adv.completed').toUpperCase(), claimed.length),
                    ...claimed.map((q) => _QuestCard(q: q, claimed: true)),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _sectionHeader(DbColors c, String label, int count, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x3, top: DbSpace.x2),
      child: Row(
        children: [
          Text(label,
              style: DbType.label.copyWith(
                color: highlight ? c.warning : c.textMuted,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w800,
              )),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: (highlight ? c.warning : c.textMuted).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text('$count',
                style: DbType.label.copyWith(
                  color: highlight ? c.warning : c.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                )),
          ),
        ],
      ),
    );
  }
}

/// `requirement_json` sometimes arrives from the API already decoded as a
/// `Map`, and sometimes as a raw JSON-encoded `String` — mirrors the
/// same ambiguity handled for `owned_cosmetic_ids` in the avatar API.
/// Falls back to the legacy `target` field, then to 1, rather than
/// throwing on an unexpected shape.
int _requirementCount(Map<String, dynamic> q) {
  final target = q['target'];
  if (target is num) return target.toInt();

  var req = q['requirement_json'];
  if (req is String && req.isNotEmpty) {
    try {
      req = jsonDecode(req);
    } catch (_) {
      req = null;
    }
  }
  if (req is Map) {
    final count = req['count'];
    if (count is num) return count.toInt();
  }
  return 1;
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.q,
    this.highlight = false,
    this.claimed = false,
    this.claiming = false,
    this.onClaim,
  });

  final Map<String, dynamic> q;
  final bool highlight;
  final bool claimed;
  final bool claiming;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final title = (q['title_en'] ?? q['title'] ?? '').toString();
    final titleAr = q['title_ar']?.toString();
    final rewardXp = (q['reward_xp'] as num?)?.toInt() ?? 0;
    final rewardGems = (q['reward_gems'] as num?)?.toInt() ?? 0;
    final target = _requirementCount(q);
    final progressRaw = q['progress'];
    final progress = (progressRaw is num ? progressRaw.toInt() : 0).clamp(0, target);
    final pct = target == 0 ? 0.0 : (progress / target).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x3),
      child: Opacity(
        opacity: claimed ? 0.62 : 1.0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x3),
          decoration: BoxDecoration(
            gradient: highlight
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      c.warning.withValues(alpha: 0.18),
                      c.surface,
                    ],
                  )
                : null,
            color: highlight ? null : c.surface,
            borderRadius: DbRadius.rLg,
            border: Border.all(
              color: highlight ? c.warning.withValues(alpha: 0.55) : c.border,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              claimed
                                  ? LucideIcons.star
                                  : highlight
                                      ? LucideIcons.sparkles
                                      : LucideIcons.scrollText,
                              size: 18,
                              color: claimed
                                  ? c.textFaint
                                  : highlight
                                      ? c.warning
                                      : c.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(title,
                                  style: DbType.title.copyWith(color: c.text)),
                            ),
                          ],
                        ),
                        if (titleAr != null && titleAr.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Text(titleAr,
                                style: DbType.body.copyWith(color: c.textMuted)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (highlight && !claimed && onClaim != null)
                    DbButton(
                      label: claiming ? '…' : context.t('adv.claim'),
                      size: DbButtonSize.sm,
                      loading: claiming,
                      onPressed: claiming ? null : onClaim,
                    )
                  else if (claimed)
                    DbPill(label: context.t('adv.claimed'), color: c.textMuted),
                ],
              ),
              if (!claimed) ...[
                const SizedBox(height: DbSpace.x3),
                Row(
                  children: [
                    Text(context.t('adv.progress').toUpperCase(),
                        style: DbType.label.copyWith(
                          color: c.textMuted, letterSpacing: 1.2,
                        )),
                    const Spacer(),
                    Text('$progress / $target',
                        style: DbType.label.copyWith(color: c.text)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 4,
                    backgroundColor: c.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation(
                      highlight ? c.warning : c.primary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: DbSpace.x3),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (rewardXp > 0) DbPill(label: context.t('ui.xp', {'v0': (rewardXp).toString()}), color: c.warning),
                  if (rewardGems > 0) DbPill(label: context.t('ui.gems', {'v0': (rewardGems).toString()}), color: c.info),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
