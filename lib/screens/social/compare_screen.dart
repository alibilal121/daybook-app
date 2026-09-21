import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:provider/provider.dart';

import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../theme/app_theme.dart';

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_friendId == null) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      _friendId = args?['friendId'] as int?;
      _username = args?['username']?.toString() ?? '';
      if (_friendId != null) _load();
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
      _error = res == null ? 'Could not load comparison' : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 40 : 20,
                vertical: wide ? 32 : 20,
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
                          _backButton(() => Navigator.pop(context)),
                          const SizedBox(width: 8),
                          Text('COMPARE', style: AppText.dateLine(p.slate)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text('Progress', style: AppText.sectionTitle(p.ink)),
                      const SizedBox(height: 6),
                      Text(
                        'You vs $_username',
                        style: AppText.body(p.slate),
                      ),
                      const SizedBox(height: 24),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: const DbGridShimmer(items: 4, columns: 2, aspect: 1.2),
                          ),
                        )
                      else if (_error != null)
                        _errorBox(_error!)
                      else if (_data != null)
                        ..._buildComparison(_data!),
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

  List<Widget> _buildComparison(Map<String, CompareStats> d) {
    final me = d['me']!;
    final friend = d['friend']!;

    return [
      _headerRow(me.username, friend.username),
      const SizedBox(height: 12),
      _statRow('Total XP', me.totalXp, friend.totalXp, '⭐'),
      _statRow('Current streak', me.streak, friend.streak, '🔥'),
      _statRow('Longest streak', me.longestStreak, friend.longestStreak, '🏆'),
      _statRow(
          'Lessons done', me.lessonsCompleted, friend.lessonsCompleted, '🎓'),
      _statRow('Units done', me.unitsCompleted, friend.unitsCompleted, '📚'),
      _statRow('Achievements', me.achievementsCount, friend.achievementsCount,
          '🎖️'),
      _statRow('Speaking', me.speakingCount, friend.speakingCount, '🎤'),
      _statRow('Roleplay', me.roleplayCount, friend.roleplayCount, '🎭'),
    ];
  }

  Widget _headerRow(String meName, String friendName) {
    return Row(
      children: [
        const SizedBox(width: 110),
        Expanded(
          child: Center(
            child: Text(
              meName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.green,
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Text(
              friendName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.neutral700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statRow(String label, int mine, int theirs, String icon) {
    final iWin = mine > theirs;
    final theyWin = theirs > mine;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Row(
              children: [
                Text(icon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.neutral600,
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
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: iWin ? AppColors.green : AppColors.neutral700,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                '$theirs',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: theyWin ? AppColors.green : AppColors.neutral700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBox(String msg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alertCircle, color: Colors.redAccent),
          const SizedBox(width: 12),
          Expanded(child: Text(msg)),
        ],
      ),
    );
  }

  Widget _backButton(VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.neutral200, width: 2),
          ),
          child: const Icon(LucideIcons.arrowLeft,
              color: AppColors.neutral700, size: 22),
        ),
      ),
    );
  }
}
