import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../widgets/db/db.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final Set<int> _busyIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SocialProvider>().loadAll();
    });
  }

  Future<void> _act(
    int requestId,
    Future<bool> Function(int) action,
    String failureMessage,
  ) async {
    if (_busyIds.contains(requestId)) return;
    setState(() => _busyIds.add(requestId));
    final ok = await action(requestId);
    if (!mounted) return;
    setState(() => _busyIds.remove(requestId));
    if (!ok) {
      final c = DbColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureMessage), backgroundColor: c.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('auto.friend_requests'))),
      body: SafeArea(
        child: Consumer<SocialProvider>(
          builder: (context, social, _) {
            final loading = social.loading &&
                social.incomingRequests.isEmpty &&
                social.outgoingRequests.isEmpty;
            final hasError = social.error != null &&
                social.incomingRequests.isEmpty &&
                social.outgoingRequests.isEmpty;

            if (loading) {
              return const Padding(
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 5, showAvatar: true),
              );
            }

            if (hasError) {
              return DbEmptyState(
                icon: LucideIcons.wifiOff,
                title: context.t('auto.couldnt_load_requests'),
                body: social.error,
                actionLabel: context.t('common.retry'),
                onAction: () => social.loadAll(),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return RefreshIndicator(
                  onRefresh: () => social.loadAll(),
                  color: c.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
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
                            _sectionHeader(c, context.t('auto.incoming'),
                                social.incomingRequests.length),
                            const SizedBox(height: DbSpace.x2 + 2),
                            if (social.incomingRequests.isEmpty)
                              _empty(c, context.t('social.noIncoming'))
                            else
                              ...social.incomingRequests.map((r) => Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: DbSpace.x2 + 2),
                                    child: _incomingCard(c, r, social),
                                  )),
                            const SizedBox(height: DbSpace.x6),
                            _sectionHeader(c, context.t('social.sent'),
                                social.outgoingRequests.length),
                            const SizedBox(height: DbSpace.x2 + 2),
                            if (social.outgoingRequests.isEmpty)
                              _empty(c, context.t('auto.no_sent_requests'))
                            else
                              ...social.outgoingRequests.map((r) => Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: DbSpace.x2 + 2),
                                    child: _outgoingCard(c, r, social),
                                  )),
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

  Widget _sectionHeader(DbColors c, String label, int count) {
    return Row(
      children: [
        Text(label.toUpperCase(),
            style: DbType.label.copyWith(color: c.textMuted)),
        const SizedBox(width: DbSpace.x2),
        DbPill(label: '$count', color: c.textMuted),
      ],
    );
  }

  Widget _empty(DbColors c, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x6),
      alignment: Alignment.center,
      child: Text(text, style: DbType.body.copyWith(color: c.textMuted)),
    );
  }

  Widget _incomingCard(DbColors c, FriendRequest r, SocialProvider social) {
    final busy = _busyIds.contains(r.id);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
                color: c.primarySubtle, borderRadius: DbRadius.rLg),
            child: Center(
              child: Text(
                r.username.isNotEmpty ? r.username[0].toUpperCase() : '?',
                style: DbType.titleLg.copyWith(color: c.primary, fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.username,
                    style:
                        DbType.titleLg.copyWith(color: c.text, fontSize: 15)),
                const SizedBox(height: 2),
                _socialStats(r.streak, r.totalXp, c.textMuted),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: DbSpace.x3),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else ...[
            IconButton(
              onPressed: () => _act(r.id, social.rejectRequest,
                  context.t('auto.failed_to_decline_request')),
              icon: Icon(LucideIcons.x, size: 18, color: c.textMuted),
              style: IconButton.styleFrom(
                  backgroundColor: c.surfaceAlt,
                  shape: RoundedRectangleBorder(borderRadius: DbRadius.rMd)),
            ),
            const SizedBox(width: DbSpace.x2),
            IconButton(
              onPressed: () => _act(r.id, social.acceptRequest,
                  context.t('auto.failed_to_accept_request')),
              icon:
                  const Icon(LucideIcons.check, size: 18, color: Colors.white),
              style: IconButton.styleFrom(
                  backgroundColor: c.primary,
                  shape: RoundedRectangleBorder(borderRadius: DbRadius.rMd)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _outgoingCard(DbColors c, FriendRequest r, SocialProvider social) {
    final busy = _busyIds.contains(r.id);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration:
                BoxDecoration(color: c.surfaceAlt, borderRadius: DbRadius.rLg),
            child: Center(
              child: Text(
                r.username.isNotEmpty ? r.username[0].toUpperCase() : '?',
                style:
                    DbType.titleLg.copyWith(color: c.textMuted, fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Text(r.username,
                style: DbType.titleLg.copyWith(color: c.text, fontSize: 15)),
          ),
          DbButton(
            label: context.t('common.cancel'),
            variant: DbButtonVariant.secondary,
            size: DbButtonSize.sm,
            loading: busy,
            onPressed: busy
                ? null
                : () => _act(r.id, social.cancelRequest,
                    context.t('auto.failed_to_cancel_request')),
          ),
        ],
      ),
    );
  }
}

/// Consistent compact stat symbols shared with the learning UI.
Widget _socialStats(int streak, int xp, Color color) => Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      runSpacing: 2,
      children: [
        const Icon(LucideIcons.flame, size: 13, color: Color(0xFFE88A28)),
        Text('$streak', style: DbType.caption.copyWith(color: color)),
        const SizedBox(width: 5),
        const Icon(LucideIcons.star, size: 13, color: Color(0xFFE4A42A)),
        Text('$xp', style: DbType.caption.copyWith(color: color)),
      ],
    );
