import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../models/social.dart';
import '../../providers/chat_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/social_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/social/block_user_button.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key, required this.userId});
  final int userId;
  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  UserProfile? _profile;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final social = context.read<SocialProvider>();
    final p = await social.loadUserProfile(widget.userId);
    if (!mounted) return;
    setState(() {
      _profile = p;
      _loading = false;
    });
  }

  Future<void> _sendRequest() async {
    if (_sending || _profile == null) return;
    setState(() => _sending = true);
    final social = context.read<SocialProvider>();
    final ok = await social.sendRequest(_profile!.id);
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) {
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.failed_to_send_code'))),
      );
    }
  }

  Future<void> _message() async {
    debugPrint('[MSG-1] _message entered');
    final chat = context.read<ChatProvider>();
    debugPrint('[MSG-2] got ChatProvider');
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final fallback = context.t('auto.couldnt_start_chat_try_again');
    debugPrint('[MSG-3] about to await createDirectWithReason');
    final (conv, err) = await chat.createDirectWithReason(widget.userId);
    debugPrint('[MSG-4] createDirect returned: conv=$conv err=$err');
    debugPrint('[MSG] conv.id = ${conv?.id}');
    if (!mounted) return;
    if (conv != null) {
      debugPrint('[MSG] navigating to /chat/thread with chatId=${conv.id}');
      nav.pushNamed('/chat/thread', arguments: {'chatId': conv.id});
    } else {
      debugPrint('[MSG] failed, showing snackbar: ${err ?? fallback}');
      messenger.showSnackBar(SnackBar(content: Text(err ?? fallback)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        title: Text(_profile?.username ?? ''),
      ),
      body: _buildBody(context, c),
    );
  }

  Widget _hiddenStats(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x6),
      child: Column(
        children: [
          Icon(LucideIcons.lock, size: 32, color: c.textMuted),
          const SizedBox(height: DbSpace.x3),
          Text(
            context.t('profile.statsHidden'),
            style: DbType.title.copyWith(color: c.text),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DbSpace.x1),
          Text(
            context.t('profile.statsHiddenSub'),
            style: DbType.body.copyWith(color: c.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, DbColors c) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final p = _profile;
    if (p == null) {
      return DbEmptyState(
        icon: LucideIcons.userX,
        title: context.t('auto.no_users_found'),
        body: context.t('auto.check_your_connection_and_try_again'),
        actionLabel: context.t('common.retry'),
        onAction: _load,
      );
    }
    return SingleChildScrollView(
      key: const ValueKey('loaded'),
      padding: const EdgeInsets.fromLTRB(
        DbSpace.x6, DbSpace.x6, DbSpace.x6, DbSpace.x12,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _userCard(context, p),
              if (!p.isSelf) ...[
                const SizedBox(height: DbSpace.x5),
                _actions(context, p),
              ],
              const SizedBox(height: DbSpace.x5),
              if (p.statsVisible) ...[
                _statsStrip(context, p),
              ] else ...[
                _hiddenStats(context),
              ],
              if (p.statsVisible && p.streakCalendar.isNotEmpty) ...[
                const SizedBox(height: DbSpace.x5),
                _streakCard(context, p),
              ],
              if (p.statsVisible && p.school.hasAny) ...[
                const SizedBox(height: DbSpace.x5),
                _schoolCard(context, p),
              ],
              if (p.statsVisible && (p.language.hasAny || p.unitsCompleted > 0)) ...[
                const SizedBox(height: DbSpace.x5),
                _languageCard(context, p),
              ],
              if (p.statsVisible && p.activity.hasAny) ...[
                const SizedBox(height: DbSpace.x5),
                _activityCard(context, p),
              ],
              if (p.statsVisible && p.recentAchievements.isNotEmpty) ...[
                const SizedBox(height: DbSpace.x5),
                _achievementsCard(context, p),
              ],
              if (p.statsVisible) ...[
                const SizedBox(height: DbSpace.x5),
                _detailStats(context, p),
              ],
              if (!p.isSelf) ...[
                const SizedBox(height: DbSpace.x5),
                Center(
                  child: BlockUserButton(
                    userId: p.id,
                    username: p.username,
                    compact: true,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static const double _bannerHeight = 140;
  static const double _avatarSize = 88;

  Widget _userCard(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    return DbCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DbRadius.xl),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: _bannerHeight),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DbSpace.x6, DbSpace.x3, DbSpace.x6, DbSpace.x6,
                  ),
                  child: _identityBlock(context, p),
                ),
              ],
            ),
            Positioned(
              top: 0, left: 0, right: 0, height: _bannerHeight,
              child: _banner(context, p.coverUrl),
            ),
            Positioned(
              top: _bannerHeight - _avatarSize / 2,
              left: DbSpace.x6,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.surface,
                ),
                child: _avatar(p, c),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _banner(BuildContext context, String? coverUrl) {
    final c = DbColors.of(context);
    final fallback = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c.primary, c.accent],
      ),
    );
    if (coverUrl == null || coverUrl.isEmpty) {
      return DecoratedBox(decoration: fallback);
    }
    return Image.network(
      coverUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: _bannerHeight,
      errorBuilder: (_, __, ___) => DecoratedBox(decoration: fallback),
    );
  }

  Widget _avatar(UserProfile p, DbColors c) {
    final initial = p.username.isNotEmpty ? p.username[0].toUpperCase() : '?';
    final child = (p.avatar != null && p.avatar!.isNotEmpty)
        ? Image.network(
            p.avatar!,
            width: _avatarSize,
            height: _avatarSize,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _initial(initial, c),
          )
        : _initial(initial, c);
    return ClipOval(
      child: SizedBox(width: _avatarSize, height: _avatarSize, child: child),
    );
  }

  Widget _initial(String initial, DbColors c) {
    return Container(
      color: c.primary.withValues(alpha: 0.15),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: c.primary,
        ),
      ),
    );
  }

  Widget _identityBlock(BuildContext context, UserProfile p) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 420;
        final identity = _identity(context, p);
        final xp = _totalXp(context, p, alignEnd: wide);
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: identity),
              const SizedBox(width: DbSpace.x3),
              xp,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            identity,
            const SizedBox(height: DbSpace.x4),
            xp,
          ],
        );
      },
    );
  }

  Widget _identity(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final chips = <Widget>[];
    if (p.isFriend) {
      chips.add(DbPill(
        label: context.t('auto.friends'),
        icon: LucideIcons.users,
        color: c.primary,
      ));
    }
    if (p.streak > 0) {
      chips.add(DbPill(
        label: '${p.streak} ${context.t('common.days')}',
        icon: LucideIcons.flame,
        color: c.accent,
      ));
    }
    if (p.activeDays > 0) {
      chips.add(DbPill(
        label: '${p.activeDays} ${context.t('profile.activeDays')}',
        icon: LucideIcons.calendar,
        color: c.info,
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          p.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DbType.heading.copyWith(color: c.text),
        ),
        if (p.memberSince != null) ...[
          const SizedBox(height: 2),
          Text(
            '${context.t('profile.joined')} ${_fmtDate(p.memberSince!)}',
            style: DbType.caption.copyWith(color: c.textMuted),
          ),
        ],
        if (chips.isNotEmpty) ...[
          const SizedBox(height: DbSpace.x3),
          Wrap(
            spacing: DbSpace.x2,
            runSpacing: DbSpace.x1 + 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: chips,
          ),
        ],
      ],
    );
  }

  Widget _totalXp(BuildContext context, UserProfile p, {bool alignEnd = true}) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.t('profile.totalXp').toUpperCase(),
          style: DbType.label.copyWith(color: c.textFaint),
        ),
        const SizedBox(height: DbSpace.x1),
        Text(
          _thousands(p.totalXp),
          style: DbType.display.copyWith(color: c.text),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context, UserProfile p) {
    debugPrint('[ACTIONS] isBlocked=${p.isBlocked} isSelf=${p.isSelf} isFriend=${p.isFriend} alreadyRequested=${p.alreadyRequested} canMessage=${p.canMessage}');
    final children = <Widget>[];

    // Only render Message button if backend says the target allows it.
    if (p.canMessage && !p.isBlocked) {
      children.add(Expanded(
        child: DbButton(
          label: context.t('chat.title'),
          icon: LucideIcons.messageCircle,
          variant: DbButtonVariant.secondary,
          onPressed: _message,
        ),
      ));
    }

    if (p.isFriend) {
      if (children.isNotEmpty) children.add(const SizedBox(width: DbSpace.x3));
      children.add(Expanded(child: DbButton(
        label: context.t('auto.friends'),
        icon: LucideIcons.check, onPressed: null,
      )));
    } else if (p.alreadyRequested) {
      if (children.isNotEmpty) children.add(const SizedBox(width: DbSpace.x3));
      children.add(Expanded(child: DbButton(
        label: context.t('auto.request_sent'),
        icon: LucideIcons.check, loading: _sending, onPressed: null,
      )));
    } else {
      if (children.isNotEmpty) children.add(const SizedBox(width: DbSpace.x3));
      children.add(Expanded(child: DbButton(
        label: context.t('auto.add_a_friend'),
        icon: LucideIcons.userPlus, loading: _sending, onPressed: _sendRequest,
      )));
    }

    if (children.isEmpty) return const SizedBox.shrink();
    return Row(children: children);
  }

  Widget _statsStrip(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final cards = [
      _StatData(icon: LucideIcons.flame, iconColor: c.accent,
          label: context.t('profile.streak').toUpperCase(), value: '${p.streak}'),
      _StatData(icon: LucideIcons.star, iconColor: c.warning,
          label: context.t('profile.totalXp').toUpperCase(), value: _thousands(p.totalXp)),
      _StatData(icon: LucideIcons.gem, iconColor: c.info,
          label: context.t('profile.gems').toUpperCase(), value: _thousands(p.gems)),
      _StatData(icon: LucideIcons.award, iconColor: c.primary,
          label: context.t('profile.achievements').toUpperCase(), value: '${p.achievementsCount}'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 640;
        return GridView.count(
          crossAxisCount: wide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: DbSpace.x3,
          crossAxisSpacing: DbSpace.x3,
          childAspectRatio: 1.9,
          children: cards.map((d) => _statCard(context, d)).toList(),
        );
      },
    );
  }

  Widget _statCard(BuildContext context, _StatData d) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x4, vertical: DbSpace.x3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(d.icon, size: 16, color: d.iconColor),
              const SizedBox(width: DbSpace.x2),
              Expanded(child: Text(d.label,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: DbType.label.copyWith(color: c.textMuted))),
            ],
          ),
          const SizedBox(height: DbSpace.x2),
          Text(d.value,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: DbType.display.copyWith(color: c.text, fontSize: 20)),
        ],
      ),
    );
  }

  Widget _streakCard(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final activeDays = p.streakCalendar.where((d) => d.active).length;
    return _SectionCard(
      title: context.t('profile.streak'),
      icon: LucideIcons.flame,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$activeDays / 30',
            style: DbType.titleLg.copyWith(color: c.text)),
          const SizedBox(height: DbSpace.x1),
          Text(context.t('profile.activeDays'),
            style: DbType.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: DbSpace.x4),
          _Heatmap(days: p.streakCalendar, color: c.primary, border: c.border),
        ],
      ),
    );
  }

  Widget _schoolCard(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final s = p.school;
    return _SectionCard(
      title: context.t('nav.school'),
      icon: LucideIcons.graduationCap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _miniStat(context, c, LucideIcons.bookOpen,
                  '${s.lessonsPassed}/${s.lessonsTotal}', context.t('profile.lessons'))),
              const SizedBox(width: DbSpace.x3),
              Expanded(child: _miniStat(context, c, LucideIcons.target,
                  '${s.assessmentsTaken}', context.t('profile.stats'))),
            ],
          ),
          if (s.lessonsAvgScore != null) ...[
            const SizedBox(height: DbSpace.x3),
            _ProgressBar(
              label: context.t('auto.accuracy'),
              value: (s.lessonsAvgScore! * 100).clamp(0, 100) / 100,
              display: '${(s.lessonsAvgScore! * 100).round()}%',
              color: c.primary,
              border: c.border,
            ),
          ],
          if (s.activeSubjects.isNotEmpty) ...[
            const SizedBox(height: DbSpace.x4),
            Text(context.t('school.subjects').toUpperCase(),
              style: DbType.label.copyWith(color: c.textMuted)),
            const SizedBox(height: DbSpace.x2),
            Wrap(
              spacing: DbSpace.x2,
              runSpacing: DbSpace.x2,
              children: s.activeSubjects
                  .map((sub) => _SubjectChip(label: sub.display(isAr: isAr)))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _languageCard(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final l = p.language;
    return _SectionCard(
      title: context.t('nav.learn'),
      icon: LucideIcons.bookOpen,
      child: Row(
        children: [
          Expanded(child: _miniStat(context, c, LucideIcons.play,
              '${l.coursesActive}', context.t('learning.active'))),
          const SizedBox(width: DbSpace.x2),
          Expanded(child: _miniStat(context, c, LucideIcons.checkCircle,
              '${l.coursesCompleted}', context.t('auto.completed_nice_work'))),
          const SizedBox(width: DbSpace.x2),
          Expanded(child: _miniStat(context, c, LucideIcons.bookMarked,
              '${p.unitsCompleted}', context.t('profile.units'))),
        ],
      ),
    );
  }

  Widget _activityCard(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final a = p.activity;
    return _SectionCard(
      title: context.t('profile.stats'),
      icon: LucideIcons.trendingUp,
      child: Row(
        children: [
          Expanded(child: _miniStat(context, c, LucideIcons.mic,
              '${a.speakingGraded}', context.t('practice.speaking'))),
          const SizedBox(width: DbSpace.x2),
          Expanded(child: _miniStat(context, c, LucideIcons.messagesSquare,
              '${a.roleplayCompleted}/${a.roleplayTotal}', context.t('practice.roleplay'))),
          const SizedBox(width: DbSpace.x2),
          Expanded(child: _miniStat(context, c, LucideIcons.calendar,
              '${p.activeDays}', context.t('profile.activeDays'))),
        ],
      ),
    );
  }

  Widget _achievementsCard(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    return _SectionCard(
      title: context.t('profile.achievements'),
      icon: LucideIcons.award,
      child: Wrap(
        spacing: DbSpace.x3,
        runSpacing: DbSpace.x3,
        children: p.recentAchievements
            .map((a) => _AchievementTile(a: a, border: c.border))
            .toList(),
      ),
    );
  }

  Widget _detailStats(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final items = [
      _DetailData(LucideIcons.graduationCap, '${p.lessonsCompleted}',
          context.t('profile.lessons').toUpperCase()),
      _DetailData(LucideIcons.bookOpen, '${p.unitsCompleted}',
          context.t('profile.units').toUpperCase()),
      _DetailData(LucideIcons.award, '${p.achievementsCount}',
          context.t('profile.achievements').toUpperCase()),
      _DetailData(LucideIcons.trophy, '${p.longestStreak}',
          context.t('profile.longestStreak').toUpperCase()),
      _DetailData(LucideIcons.flame, '${p.streak}',
          context.t('profile.streak').toUpperCase()),
      _DetailData(LucideIcons.calendar, '${p.activeDays}',
          context.t('profile.activeDays').toUpperCase()),
    ];
    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x4,
            ),
            child: Row(
              children: [
                Expanded(child: Text(context.t('profile.stats'),
                  style: DbType.title.copyWith(color: c.text))),
                Icon(LucideIcons.trendingUp, size: 16, color: c.textMuted),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 640;
              final cols = wide ? 3 : 2;
              final rows = wide ? 2 : 3;
              return Column(
                children: [
                  for (int r = 0; r < rows; r++)
                    Row(
                      children: [
                        for (int col = 0; col < cols; col++)
                          Expanded(
                            child: _detailTile(context, items[r * cols + col],
                                showRight: col < cols - 1,
                                showBottom: r < rows - 1),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _detailTile(BuildContext context, _DetailData d,
      {required bool showRight, required bool showBottom}) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.all(DbSpace.x5),
      decoration: BoxDecoration(
        border: Border(
          right: showRight ? BorderSide(color: c.border) : BorderSide.none,
          bottom: showBottom ? BorderSide(color: c.border) : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: c.primarySubtle,
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Icon(d.icon, size: 18, color: c.primary),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(d.value, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: DbType.titleLg.copyWith(color: c.text)),
                const SizedBox(height: DbSpace.x1),
                Text(d.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: DbType.label.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, DbColors c, IconData icon,
      String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: c.primary),
            const SizedBox(width: 4),
            Expanded(child: Text(value,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: DbType.title.copyWith(color: c.text))),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: DbType.caption.copyWith(color: c.textMuted)),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.icon, required this.child});
  final String title;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x4,
            ),
            child: Row(
              children: [
                Expanded(child: Text(title,
                    style: DbType.title.copyWith(color: c.text))),
                Icon(icon, size: 16, color: c.textMuted),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          Padding(
            padding: const EdgeInsets.all(DbSpace.x5),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days, required this.color, required this.border});
  final List<StreakDay> days;
  final Color color;
  final Color border;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const cols = 15;
        final spacing = 4.0;
        final cell = (constraints.maxWidth - (cols - 1) * spacing) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: days.map((d) {
            return Container(
              width: cell,
              height: cell,
              decoration: BoxDecoration(
                color: d.active ? color : color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: border, width: 0.5),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.label, required this.value, required this.display,
    required this.color, required this.border,
  });
  final String label;
  final double value;
  final String display;
  final Color color;
  final Color border;
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label,
                style: DbType.caption.copyWith(color: c.textMuted))),
            Text(display, style: DbType.caption.copyWith(
                color: c.text, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: DbSpace.x1),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: border,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _SubjectChip extends StatelessWidget {
  const _SubjectChip({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x3, vertical: DbSpace.x2,
      ),
      decoration: BoxDecoration(
        color: c.primarySubtle,
        borderRadius: DbRadius.rMd,
      ),
      child: Text(label,
          style: DbType.caption.copyWith(
              color: c.text, fontWeight: FontWeight.w600)),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.a, required this.border});
  final RecentAchievement a;
  final Color border;
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Tooltip(
      message: a.name,
      child: Container(
        width: 56, height: 56,
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: DbRadius.rMd,
          border: Border.all(color: border),
        ),
        alignment: Alignment.center,
        child: Text(a.icon, style: const TextStyle(fontSize: 24)),
      ),
    );
  }
}

class _StatData {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  _StatData({
    required this.icon, required this.iconColor,
    required this.label, required this.value,
  });
}

class _DetailData {
  final IconData icon;
  final String value;
  final String label;
  _DetailData(this.icon, this.value, this.label);
}

String _thousands(int? n) {
  final v = n ?? 0;
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return v < 0 ? '-$buf' : buf.toString();
}

String _fmtDate(DateTime d) {
  const months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec',
  ];
  return '${months[d.month - 1]} ${d.year}';
}
