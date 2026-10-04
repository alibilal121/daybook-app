import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../models/social.dart';
import '../../providers/chat_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/social_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';
import '../../widgets/daybook_ui/profile_parts.dart';
import '../../widgets/social/block_user_button.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Someone else's profile — same visual family as ProfileScreen (cover,
// ringed avatar, summary card, stat grids) so "me" and "them" feel alike.
// Logic (loading, friend request, message, block) is unchanged.
// ═══════════════════════════════════════════════════════════════════════════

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
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: c.text,
        title: Text(
          _profile?.username ?? '',
          style: DbType.title.copyWith(
            color: c.text,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _buildBody(context, c),
      ),
    );
  }

  Widget _buildBody(BuildContext context, DbColors c) {
    if (_loading) {
      return const UserProfileSkeleton(key: ValueKey('loading'));
    }
    final p = _profile;
    if (p == null) {
      return DbEmptyState(
        key: const ValueKey('empty'),
        icon: LucideIcons.userX,
        title: context.t('auto.no_users_found'),
        body: context.t('auto.check_your_connection_and_try_again'),
        actionLabel: context.t('common.retry'),
        onAction: _load,
      );
    }

    final visible = p.statsVisible;
    return DayPage(
      key: const ValueKey('loaded'),
      header: _header(context, p),
      sections: [
        _identity(context, p),
        if (!p.isSelf) _actions(context, p),
        visible ? _summary(context, p) : _hiddenStats(context),
        if (visible && p.streakCalendar.isNotEmpty) _streakCard(context, p),
        if (visible && p.school.hasAny) _schoolCard(context, p),
        if (visible && (p.language.hasAny || p.unitsCompleted > 0))
          _languageCard(context, p),
        if (visible && p.activity.hasAny) _activityCard(context, p),
        if (visible && p.recentAchievements.isNotEmpty)
          _achievementsCard(context, p),
        if (visible) _detailStats(context, p),
        if (!p.isSelf)
          Center(
            child: BlockUserButton(
              userId: p.id,
              username: p.username,
              compact: true,
            ),
          ),
      ],
    );
  }

  // ── Header: cover + ringed avatar ─────────────────────────────────────

  static const double _coverHeight = 170;
  static const double _avatarSize = 96;
  static const double _ring = _avatarSize + PfAvatarRing.extra;

  Widget _header(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        PfCover(height: _coverHeight, url: p.coverUrl),
        Positioned(
          top: _coverHeight - _ring / 2,
          left: 0,
          right: 0,
          child: Center(child: PfAvatarRing(child: _avatar(p, c))),
        ),
      ],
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
      errorBuilder: (_, __, ___) => _initial(initial, p.username),
    )
        : _initial(initial, p.username);
    return ClipOval(
      child: SizedBox(width: _avatarSize, height: _avatarSize, child: child),
    );
  }

  /// Telegram-style: colour picked from the name, soft vertical gradient.
  Widget _initial(String initial, String seed) {
    final tone = DayTone.avatarFor(seed);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(tone, Colors.white, 0.22)!, tone],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  // ── Identity ──────────────────────────────────────────────────────────

  Widget _identity(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: _ring / 2 + 10),
        Text(
          p.username,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DbType.heading.copyWith(
            color: c.text,
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        if (p.memberSince != null) ...[
          const SizedBox(height: 3),
          Text(
            '${context.t('profile.joined')} ${_fmtDate(p.memberSince!)}',
            textAlign: TextAlign.center,
            style: DbType.body.copyWith(color: c.textMuted),
          ),
        ],
        if (p.isFriend) ...[
          const SizedBox(height: 12),
          Center(
            child: DayChip(
              icon: LucideIcons.users,
              label: context.t('auto.friends'),
              tint: c.primary,
            ),
          ),
        ],
      ],
    );
  }

  // ── Actions (same rules as before, new buttons) ───────────────────────

  Widget _actions(BuildContext context, UserProfile p) {
    debugPrint('[ACTIONS] isBlocked=${p.isBlocked} isSelf=${p.isSelf} isFriend=${p.isFriend} alreadyRequested=${p.alreadyRequested} canMessage=${p.canMessage}');
    final children = <Widget>[];

    // Only render Message button if backend says the target allows it.
    if (p.canMessage && !p.isBlocked) {
      children.add(Expanded(
        child: _ActionButton(
          label: context.t('chat.title'),
          icon: LucideIcons.messageCircle,
          onPressed: _message,
        ),
      ));
    }

    if (p.isFriend) {
      if (children.isNotEmpty) children.add(const SizedBox(width: 10));
      children.add(Expanded(
        child: _ActionButton(
          label: context.t('auto.friends'),
          icon: LucideIcons.check,
          onPressed: null,
        ),
      ));
    } else if (p.alreadyRequested) {
      if (children.isNotEmpty) children.add(const SizedBox(width: 10));
      children.add(Expanded(
        child: _ActionButton(
          label: context.t('auto.request_sent'),
          icon: LucideIcons.check,
          loading: _sending,
          onPressed: null,
        ),
      ));
    } else {
      if (children.isNotEmpty) children.add(const SizedBox(width: 10));
      children.add(Expanded(
        child: _ActionButton(
          label: context.t('auto.add_a_friend'),
          icon: LucideIcons.userPlus,
          loading: _sending,
          primary: true,
          onPressed: _sendRequest,
        ),
      ));
    }

    if (children.isEmpty) return const SizedBox.shrink();
    return Row(children: children);
  }

  // ── Stats ─────────────────────────────────────────────────────────────

  Widget _summary(BuildContext context, UserProfile p) {
    return PfSummary(
      cells: [
        PfSummaryCell(
          icon: LucideIcons.flame,
          tint: DayTone.orange,
          value: '${p.streak}',
          label: context.t('profile.streak'),
        ),
        PfSummaryCell(
          icon: LucideIcons.zap,
          tint: DayTone.amber,
          value: _thousands(p.totalXp),
          label: context.t('profile.totalXp'),
        ),
        PfSummaryCell(
          icon: LucideIcons.gem,
          tint: DayTone.blue,
          value: _thousands(p.gems),
          label: context.t('profile.gems'),
        ),
        PfSummaryCell(
          icon: LucideIcons.award,
          tint: DayTone.purple,
          value: '${p.achievementsCount}',
          label: context.t('profile.achievements'),
        ),
      ],
    );
  }

  Widget _hiddenStats(BuildContext context) {
    final c = DbColors.of(context);
    return DaySurface(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        children: [
          const DayIconTile(
            icon: LucideIcons.lock,
            tint: DayTone.gray,
            size: 52,
          ),
          const SizedBox(height: 14),
          Text(
            context.t('profile.statsHidden'),
            textAlign: TextAlign.center,
            style: DbType.title.copyWith(
              color: c.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.t('profile.statsHiddenSub'),
            textAlign: TextAlign.center,
            style: DbType.body.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _streakCard(BuildContext context, UserProfile p) {
    final activeDays = p.streakCalendar.where((d) => d.active).length;
    return DaySection(
      title: context.t('profile.streak'),
      child: DaySurface(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PfMiniStat(
              icon: LucideIcons.calendarCheck,
              tint: DayTone.green,
              value: '$activeDays / 30',
              label: context.t('profile.activeDays'),
            ),
            const SizedBox(height: 18),
            PfHeatmap(
              levels: [for (final d in p.streakCalendar) d.active ? 1.0 : 0.0],
              lessLabel: dayTr(context, 'profile.less', 'Less'),
              moreLabel: dayTr(context, 'profile.more', 'More'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _schoolCard(BuildContext context, UserProfile p) {
    final c = DbColors.of(context);
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final s = p.school;
    return DaySection(
      title: context.t('nav.school'),
      child: DaySurface(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: PfMiniStat(
                    icon: LucideIcons.bookOpen,
                    tint: DayTone.blue,
                    value: '${s.lessonsPassed}/${s.lessonsTotal}',
                    label: context.t('profile.lessons'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PfMiniStat(
                    icon: LucideIcons.target,
                    tint: DayTone.red,
                    value: '${s.assessmentsTaken}',
                    label: context.t('profile.stats'),
                  ),
                ),
              ],
            ),
            if (s.lessonsAvgScore != null) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    context.t('auto.accuracy'),
                    style: DbType.caption.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(s.lessonsAvgScore! * 100).round()}%',
                    style: DbType.caption.copyWith(
                      color: c.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DayProgressBar(
                value: (s.lessonsAvgScore! * 100).clamp(0, 100) / 100,
                track: c.primary.withValues(alpha: 0.12),
                fill: c.primary,
                height: 8,
              ),
            ],
            if (s.activeSubjects.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                context.t('school.subjects'),
                style: DbType.caption.copyWith(
                  color: c.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sub in s.activeSubjects)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: c.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        sub.display(isAr: isAr),
                        style: DbType.caption.copyWith(
                          color: c.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _languageCard(BuildContext context, UserProfile p) {
    final l = p.language;
    return DaySection(
      title: context.t('nav.learn'),
      child: PfStatGrid(
        items: [
          PfStat(LucideIcons.play, DayTone.blue, '${l.coursesActive}',
              context.t('learning.active')),
          PfStat(LucideIcons.checkCircle, DayTone.green,
              '${l.coursesCompleted}', context.t('auto.completed_nice_work')),
          PfStat(LucideIcons.bookMarked, DayTone.teal, '${p.unitsCompleted}',
              context.t('profile.units')),
        ],
      ),
    );
  }

  Widget _activityCard(BuildContext context, UserProfile p) {
    final a = p.activity;
    return DaySection(
      title: context.t('nav.practice'),
      child: PfStatGrid(
        columns: 2,
        items: [
          PfStat(LucideIcons.mic, DayTone.pink, '${a.speakingGraded}',
              context.t('practice.speaking')),
          PfStat(
              LucideIcons.messagesSquare,
              DayTone.purple,
              '${a.roleplayCompleted}/${a.roleplayTotal}',
              context.t('practice.roleplay')),
        ],
      ),
    );
  }

  Widget _achievementsCard(BuildContext context, UserProfile p) {
    return DaySection(
      title: context.t('profile.achievements'),
      child: DaySurface(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 14,
          children: [
            for (final a in p.recentAchievements) _AchievementTile(a: a),
          ],
        ),
      ),
    );
  }

  /// Only what the summary above doesn't already show.
  Widget _detailStats(BuildContext context, UserProfile p) {
    return DaySection(
      title: context.t('profile.stats'),
      child: PfStatGrid(
        items: [
          PfStat(LucideIcons.graduationCap, DayTone.blue,
              '${p.lessonsCompleted}', context.t('profile.lessons')),
          PfStat(LucideIcons.trophy, DayTone.orange, '${p.longestStreak}',
              context.t('profile.longestStreak')),
          PfStat(LucideIcons.calendar, DayTone.green, '${p.activeDays}',
              context.t('profile.activeDays')),
        ],
      ),
    );
  }
}

// ── Buttons & tiles ──────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.loading = false,
    this.primary = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final fg = primary ? Colors.white : c.primary;
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor:
          primary ? c.primary : c.primary.withValues(alpha: 0.10),
          foregroundColor: fg,
          disabledBackgroundColor: c.primary.withValues(alpha: 0.07),
          disabledForegroundColor: c.primary.withValues(alpha: 0.75),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: loading
            ? SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: primary ? Colors.white : c.primary,
          ),
        )
            : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.body.copyWith(
                  color: onPressed == null
                      ? c.primary.withValues(alpha: 0.75)
                      : fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.a});
  final RecentAchievement a;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Tooltip(
      message: a.name,
      child: SizedBox(
        width: 66,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: DayTone.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: DayTone.amber.withValues(alpha: 0.28),
                ),
              ),
              alignment: Alignment.center,
              child: Text(a.icon, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(height: 6),
            Text(
              a.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: DbType.caption.copyWith(
                color: c.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[d.month - 1]} ${d.year}';
}
