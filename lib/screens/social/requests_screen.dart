import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../widgets/db/db.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SocialProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Friend requests')),
      body: SafeArea(
        child: Consumer<SocialProvider>(
          builder: (context, social, _) {
            return LayoutBuilder(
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
                          _sectionHeader(c, 'Incoming', social.incomingRequests.length),
                          const SizedBox(height: DbSpace.x2 + 2),
                          if (social.incomingRequests.isEmpty)
                            _empty(c, 'No incoming requests')
                          else
                            ...social.incomingRequests.map((r) => Padding(
                                  padding: const EdgeInsets.only(bottom: DbSpace.x2 + 2),
                                  child: _incomingCard(c, r, social),
                                )),

                          const SizedBox(height: DbSpace.x6),

                          _sectionHeader(c, 'Sent', social.outgoingRequests.length),
                          const SizedBox(height: DbSpace.x2 + 2),
                          if (social.outgoingRequests.isEmpty)
                            _empty(c, 'No sent requests')
                          else
                            ...social.outgoingRequests.map((r) => Padding(
                                  padding: const EdgeInsets.only(bottom: DbSpace.x2 + 2),
                                  child: _outgoingCard(c, r, social),
                                )),
                        ],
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
        Text(label.toUpperCase(), style: DbType.label.copyWith(color: c.textMuted)),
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
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: c.primarySubtle, borderRadius: DbRadius.rLg),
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
                Text(r.username, style: DbType.titleLg.copyWith(color: c.text, fontSize: 15)),
                const SizedBox(height: 2),
                Text('🔥 ${r.streak}  ·  ⭐ ${r.totalXp}', style: DbType.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => social.rejectRequest(r.id),
            icon: Icon(LucideIcons.x, size: 18, color: c.textMuted),
            style: IconButton.styleFrom(backgroundColor: c.surfaceAlt, shape: RoundedRectangleBorder(borderRadius: DbRadius.rMd)),
          ),
          const SizedBox(width: DbSpace.x2),
          IconButton(
            onPressed: () => social.acceptRequest(r.id),
            icon: const Icon(LucideIcons.check, size: 18, color: Colors.white),
            style: IconButton.styleFrom(backgroundColor: c.primary, shape: RoundedRectangleBorder(borderRadius: DbRadius.rMd)),
          ),
        ],
      ),
    );
  }

  Widget _outgoingCard(DbColors c, FriendRequest r, SocialProvider social) {
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: DbRadius.rLg),
            child: Center(
              child: Text(
                r.username.isNotEmpty ? r.username[0].toUpperCase() : '?',
                style: DbType.titleLg.copyWith(color: c.textMuted, fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Text(r.username, style: DbType.titleLg.copyWith(color: c.text, fontSize: 15)),
          ),
          DbButton(
            label: 'Cancel',
            variant: DbButtonVariant.secondary,
            size: DbButtonSize.sm,
            onPressed: () => social.cancelRequest(r.id),
          ),
        ],
      ),
    );
  }
}
