import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../widgets/db/db.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';

/// Profile's Progress menu mirrors React pages/profile/Profile.jsx:
/// the same five destinations, order, badge count, icon tints and full-width
/// grouped rows. This is not the per-course progress screen.
class ProfileProgressSection extends StatelessWidget {
  const ProfileProgressSection({
    super.key,
    required this.achievementsUnlocked,
    this.onNavigate,
  });

  final int achievementsUnlocked;

  /// Optional to allow navigation to be verified without booting the app.
  /// Production uses Navigator.pushNamed with the real registered routes.
  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final rows = [
      _ProgressDestination(
        route: '/learn/achievements',
        icon: LucideIcons.award,
        tint: DayTone.amber,
        label: ar ? 'الإنجازات' : context.t('nav.achievements'),
        subtitle: ar
            ? '$achievementsUnlocked شارات مفتوحة'
            : context.t('ui.unlocked_e31527', {'v0': (achievementsUnlocked).toString()}),
      ),
      _ProgressDestination(
        route: '/gamification/leaderboard',
        icon: LucideIcons.trophy,
        tint: DayTone.amber,
        label: ar ? 'لوحة المتصدرين' : context.t('sidebar.leader'),
        subtitle: ar ? 'اعرف ترتيبك في الدوري' : context.t('profile.subLeaderboard'),
      ),
      _ProgressDestination(
        route: '/gamification/shop',
        icon: LucideIcons.gem,
        tint: DayTone.pink,
        label: ar ? 'المتجر' : context.t('nav.shop'),
        subtitle: ar ? 'استخدم جواهرك' : context.t('dashboard.spendGems'),
      ),
      _ProgressDestination(
        route: '/speaking/review',
        icon: LucideIcons.mic,
        tint: DayTone.pink,
        label: ar ? 'تسجيلاتي' : context.t('profile.myRecordings'),
        subtitle: ar ? 'تسجيلات المحادثة السابقة' : context.t('profile.subRecordings'),
      ),
      _ProgressDestination(
        route: '/social/friends',
        icon: LucideIcons.users,
        tint: DayTone.green,
        label: ar ? 'الأصدقاء' : context.t('page.social'),
        subtitle: ar
            ? 'أضف أصدقاء وقارن التقدم وتحادث'
            : context.t('profile.subFriends'),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 6, 10),
          child: Text(
            ar ? 'التقدم' : context.t('adv.progress').toUpperCase(),
            style: DbType.label.copyWith(
              color: c.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: ar ? 0 : 0.7,
              fontSize: 12,
            ),
          ),
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.border),
          ),
          child: Column(
            children: [
              for (var index = 0; index < rows.length; index++) ...[
                if (index > 0)
                  Divider(height: 1, thickness: 1, color: c.border),
                _ProfileProgressRow(
                  key: ValueKey('profile-progress-${rows[index].route}'),
                  data: rows[index],
                  onTap: () {
                    final route = rows[index].route;
                    if (onNavigate != null) {
                      onNavigate!(route);
                    } else {
                      Navigator.pushNamed(context, route);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressDestination {
  const _ProgressDestination({
    required this.route,
    required this.icon,
    required this.tint,
    required this.label,
    required this.subtitle,
  });

  final String route;
  final IconData icon;
  final Color tint;
  final String label;
  final String subtitle;
}

class _ProfileProgressRow extends StatelessWidget {
  const _ProfileProgressRow({
    super.key,
    required this.data,
    required this.onTap,
  });

  final _ProgressDestination data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final textScale = MediaQuery.textScalerOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 82),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: data.tint.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: Icon(data.icon, size: 23, color: data.tint),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.body.copyWith(
                          color: c.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        data.subtitle,
                        maxLines: textScale.scale(1) >= 1.5 ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(
                          color: c.textMuted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  rtl ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  size: 19,
                  color: c.textFaint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
