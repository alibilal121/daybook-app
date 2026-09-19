import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SocialProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final strings = context.watch<LocaleProvider>().strings;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<SocialProvider>(
          builder: (context, social, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return RefreshIndicator(
                  onRefresh: () => social.loadAll(),
                  color: AppColors.green,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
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
                                Text(strings.t('nav.friends').toUpperCase(),
                                    style: AppText.dateLine(p.slate)),
                              ],
                            ),
                            const SizedBox(height: 20),

                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    strings.t('nav.friends'),
                                    style: AppText.sectionTitle(p.ink),
                                  ),
                                ),
                                _iconAction(
                                  icon: Icons.person_add_alt_1_rounded,
                                  onTap: () => Navigator.pushNamed(
                                      context, '/social/add'),
                                  color: AppColors.green,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${social.friends.length} friend${social.friends.length == 1 ? '' : 's'}',
                              style: AppText.body(p.slate),
                            ),
                            const SizedBox(height: 20),

                            // Requests banner
                            if (social.incomingRequests.isNotEmpty)
                              GestureDetector(
                                onTap: () => Navigator.pushNamed(
                                    context, '/social/requests'),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.green.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: AppColors.green, width: 2),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.notifications_active,
                                          color: AppColors.green),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          '${social.incomingRequests.length} pending friend request${social.incomingRequests.length == 1 ? '' : 's'}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.neutral700),
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded,
                                          color: AppColors.green),
                                    ],
                                  ),
                                ),
                              ),

                            if (social.loading && social.friends.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.green),
                                ),
                              )
                            else if (social.friends.isEmpty)
                              _emptyState()
                            else
                              ...social.friends.map(_friendCard),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.neutral200.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: Column(
        children: [
          const Text('👥', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          const Text(
            'No friends yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.neutral700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add friends to compare progress and stay motivated.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.neutral500),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/social/add'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Add a friend',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _friendCard(Friend f) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                f.username.isNotEmpty ? f.username[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.username,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.neutral700,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('🔥 ${f.streak}',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.neutral500)),
                    const SizedBox(width: 12),
                    Text('⭐ ${f.totalXp}',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.neutral500)),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showFriendActions(f),
            child: const Icon(Icons.more_horiz_rounded,
                color: AppColors.neutral500),
          ),
        ],
      ),
    );
  }

  void _showFriendActions(Friend f) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.compare_arrows_rounded,
                  color: AppColors.green),
              title: const Text('Compare progress'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(
                  context,
                  '/social/compare',
                  arguments: {'friendId': f.id, 'username': f.username},
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove_rounded,
                  color: Colors.redAccent),
              title: const Text('Remove friend',
                  style: TextStyle(color: Colors.redAccent)),
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Remove friend?'),
                    content: Text('Remove ${f.username} from your friends?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Remove',
                            style: TextStyle(color: Colors.redAccent)),
                      ),
                    ],
                  ),
                );
                if (confirm == true && mounted) {
                  await context.read<SocialProvider>().removeFriend(f.id);
                }
              },
            ),
          ],
        ),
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
          child: const Icon(Icons.arrow_back_rounded,
              color: AppColors.neutral700, size: 22),
        ),
      ),
    );
  }

  Widget _iconAction({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}
