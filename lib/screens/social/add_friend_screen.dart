import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../widgets/db/db.dart';

class AddFriendScreen extends StatefulWidget {
  const AddFriendScreen({super.key});

  @override
  State<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<SearchResult> _results = [];
  bool _searching = false;
  final Set<int> _sendingIds = {};

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      if (value.trim().length < 2) {
        setState(() => _results = []);
        return;
      }
      setState(() => _searching = true);
      final res = await context.read<SocialProvider>().searchUsers(value);
      if (!mounted) return;
      setState(() {
        _results = res;
        _searching = false;
      });
    });
  }

  Future<void> _sendRequest(SearchResult r) async {
    if (_sendingIds.contains(r.id)) return;
    setState(() => _sendingIds.add(r.id));
    final ok = await context.read<SocialProvider>().sendRequest(r.id);
    if (!mounted) return;
    setState(() => _sendingIds.remove(r.id));
    final c = DbColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? context.t('ui.request_sent_to', {'v0': (r.username).toString()})
            : context.t('chat.sendFailed')),
        backgroundColor: ok ? c.success : c.danger,
      ),
    );
    if (ok) _onChanged(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final social = context.watch<SocialProvider>();

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('auto.find_friends'))),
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
                      Text(
                          context
                              .t('auto.search_by_username_to_send_a_request'),
                          style: DbType.body.copyWith(color: c.textMuted)),
                      const SizedBox(height: DbSpace.x5),
                      TextField(
                        controller: _controller,
                        onChanged: _onChanged,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: context.t('auto.username'),
                          prefixIcon: Icon(LucideIcons.search),
                        ),
                      ),
                      const SizedBox(height: DbSpace.x5),
                      AnimatedSwitcher(
                        duration: DbMotion.base,
                        switchInCurve: DbMotion.easeOut,
                        switchOutCurve: DbMotion.easeIn,
                        child: _searching
                            ? const Padding(
                                key: ValueKey('loading'),
                                padding:
                                    EdgeInsets.symmetric(vertical: DbSpace.x2),
                                child:
                                    DbListSkeleton(rows: 3, showAvatar: true),
                              )
                            : (_results.isEmpty && _controller.text.length >= 2)
                                ? Padding(
                                    key: const ValueKey('empty'),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: DbSpace.x6),
                                    child: Center(
                                      child: Text(
                                          context.t('auto.no_users_found'),
                                          style: DbType.body
                                              .copyWith(color: c.textMuted)),
                                    ),
                                  )
                                : Column(
                                    key: const ValueKey('results'),
                                    children: _results
                                        .map((r) => Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: DbSpace.x2 + 2),
                                              child: _resultCard(c, r, social),
                                            ))
                                        .toList(),
                                  ),
                      ),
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

  Widget _resultCard(DbColors c, SearchResult r, SocialProvider social) {
    final bool alreadyFriend = r.isFriend;
    final bool pending = r.alreadyRequested;
    final bool sending = _sendingIds.contains(r.id);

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
          if (alreadyFriend)
            Text(context.t('auto.friends'),
                style: DbType.caption
                    .copyWith(color: c.primary, fontWeight: FontWeight.w700))
          else if (pending)
            Text(context.t('social.pending'),
                style: DbType.caption
                    .copyWith(color: c.textMuted, fontWeight: FontWeight.w700))
          else
            DbButton(
              label: context.t('auto.add'),
              size: DbButtonSize.sm,
              loading: sending,
              onPressed: sending ? null : () => _sendRequest(r),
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
