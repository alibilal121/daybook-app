import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../theme/app_theme.dart';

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
    final ok = await context.read<SocialProvider>().sendRequest(r.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Request sent to ${r.username}' : 'Failed to send'),
        backgroundColor: ok ? AppColors.green : Colors.redAccent,
      ),
    );
    if (ok) _onChanged(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final social = context.watch<SocialProvider>();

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
                          Text('ADD FRIEND', style: AppText.dateLine(p.slate)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text('Find friends', style: AppText.sectionTitle(p.ink)),
                      const SizedBox(height: 6),
                      Text('Search by username to send a request.',
                          style: AppText.body(p.slate)),
                      const SizedBox(height: 24),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border:
                              Border.all(color: AppColors.neutral200, width: 2),
                        ),
                        child: TextField(
                          controller: _controller,
                          onChanged: _onChanged,
                          autofocus: true,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.neutral700,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Username…',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 18, vertical: 16),
                            prefixIcon: Icon(Icons.search_rounded,
                                color: AppColors.neutral500),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_searching)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Center(
                            child: CircularProgressIndicator(
                                color: AppColors.green),
                          ),
                        )
                      else if (_results.isEmpty && _controller.text.length >= 2)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Center(
                            child: Text(
                              'No users found',
                              style: TextStyle(
                                color: AppColors.neutral500,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        )
                      else
                        ..._results.map((r) => _resultCard(r, social)),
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

  Widget _resultCard(SearchResult r, SocialProvider social) {
    final bool alreadyFriend = r.isFriend;
    final bool pending = r.alreadyRequested;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                r.username.isNotEmpty ? r.username[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.username,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.neutral700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '🔥 ${r.streak}  ·  ⭐ ${r.totalXp}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.neutral500),
                ),
              ],
            ),
          ),
          if (alreadyFriend)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('Friends',
                  style: TextStyle(
                      color: AppColors.green, fontWeight: FontWeight.w700)),
            )
          else if (pending)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('Pending',
                  style: TextStyle(
                      color: AppColors.neutral500,
                      fontWeight: FontWeight.w700)),
            )
          else
            GestureDetector(
              onTap: () => _sendRequest(r),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Add',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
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
          child: const Icon(Icons.arrow_back_rounded,
              color: AppColors.neutral700, size: 22),
        ),
      ),
    );
  }
}
