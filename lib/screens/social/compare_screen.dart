import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'package:daybook_app/widgets/db/db.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';

import '../../core/i18n/l10n.dart';
import '../../models/social.dart';
import '../../providers/social_provider.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  Map<String, CompareStats>? _data;
  bool _loading = true;
  String? _error;
  int? _friendId;
  String _username = '';

  bool _argsChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argsChecked) {
      _argsChecked = true;
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      final rawId = args?['friendId'];
      _friendId = rawId is int
          ? rawId
          : (rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? ''));
      _username = args?['username']?.toString() ?? '';
      if (_friendId != null) {
        _load();
      } else {
        setState(() {
          _loading = false;
          _error = context.t('auto.could_not_load_comparison');
        });
      }
    }
  }

  Future<void> _load() async {
    if (_friendId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await context.read<SocialProvider>().compareWith(_friendId!);
    if (!mounted) return;
    setState(() {
      _data = res;
      _loading = false;
      _error = res == null ? context.t('auto.could_not_load_comparison') : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                vertical: wide ? DbSpace.x8 : DbSpace.x5,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _backButton(c, () => Navigator.pop(context)),
                          const SizedBox(width: DbSpace.x3),
                          Text(
                            'COMPARE',
                            style: DbType.label.copyWith(
                              color: c.textMuted,
                              letterSpacing: 0.9,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DbSpace.x5),
                      Text(context.t('quests.progress'),
                          style: DbType.titleLg.copyWith(color: c.text)),
                      const SizedBox(height: DbSpace.x2),
                      Text(
                        'You vs $_username',
                        style: DbType.body.copyWith(color: c.textMuted),
                      ),
                      const SizedBox(height: DbSpace.x6),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: DbSpace.x10),
                          child: Center(
                            child: DbGridShimmer(
                                items: 4, columns: 2, aspect: 1.2),
                          ),
                        )
                      else if (_error != null)
                        _errorBox(c, _error!)
                      else if (_data != null)
                        ..._buildComparison(c, _data!),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildComparison(DbColors c, Map<String, CompareStats> d) {
    final me = d['me']!;
    final friend = d['friend']!;

    return [
      _headerRow(c, me.username, friend.username),
      const SizedBox(height: DbSpace.x3),
      _statRow(c, context.t('profile.totalXp'), me.totalXp, friend.totalXp, '⭐'),
      _statRow(c, context.t('ledger.currentStreak'), me.streak, friend.streak, '🔥'),
      _statRow(c, context.t('profile.longestStreak'), me.longestStreak, friend.longestStreak, '🏆'),
      _statRow(c, context.t('auto.lessons_done'), me.lessonsCompleted, friend.lessonsCompleted, '🎓'),
      _statRow(c, context.t('auto.units_done'), me.unitsCompleted, friend.unitsCompleted, '📚'),
      _statRow(c, context.t('profile.achievements'), me.achievementsCount, friend.achievementsCount, '🎖️'),
      _statRow(c, context.t('practice.speaking'), me.speakingCount, friend.speakingCount, '🎤'),
      _statRow(c, context.t('practice.roleplay'), me.roleplayCount, friend.roleplayCount, '🎭'),
    ];
  }

  Widget _headerRow(DbColors c, String meName, String friendName) {
    return Row(
      children: [
        const SizedBox(width: 110),
        Expanded(
          child: Center(
            child: Text(
              meName,
              style: DbType.label.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Text(
              friendName,
              style: DbType.label.copyWith(
                color: c.text,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statRow(DbColors c, String label, int mine, int theirs, String icon) {
    final iWin = mine > theirs;
    final theyWin = theirs > mine;

    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x3),
      child: DbCard(
        padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x4, vertical: DbSpace.x3),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Row(
                children: [
                  Text(icon, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: DbSpace.x2),
                  Expanded(
                    child: Text(
                      label,
                      style: DbType.caption.copyWith(
                        color: c.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Text(
                  '$mine',
                  style: DbType.titleLg.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: iWin ? c.primary : c.text,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(
                  '$theirs',
                  style: DbType.titleLg.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: theyWin ? c.primary : c.text,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBox(DbColors c, String msg) {
    return Container(
      padding: const EdgeInsets.all(DbSpace.x5),
      decoration: BoxDecoration(
        color: c.danger.withValues(alpha: 0.08),
        borderRadius: DbRadius.rLg,
        border: Border.all(color: c.danger.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.alertCircle, color: c.danger),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Text(
              msg,
              style: DbType.body.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _backButton(DbColors c, VoidCallback onTap) {
    return DbCard(
      onTap: onTap,
      radius: DbRadius.md,
      padding: const EdgeInsets.all(DbSpace.x3),
      child: Icon(LucideIcons.arrowLeft, color: c.text, size: 22),
    );
  }
}
