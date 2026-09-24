import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/i18n/l10n.dart';
import '../db/db.dart';

/// First-run notification opt-in banner.
/// Mirrors web's components/notifications/PushPrompt.jsx:
///   • waits 4s before appearing (does not pop on first paint)
///   • dismissible for 14 days
///   • skipped entirely if permission denied or token already registered
class PushPrompt extends StatefulWidget {
  const PushPrompt({super.key});

  @override
  State<PushPrompt> createState() => _PushPromptState();
}

class _PushPromptState extends State<PushPrompt> {
  static const _dismissKey = 'push_prompt_dismissed_at';
  static const _tokenKey = 'push_token';
  static const _dismissDays = 14;

  bool _visible = false;
  bool _enabling = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
  }

  Future<void> _maybeShow() async {
    if (_checked) return;
    _checked = true;
    if (!mounted) return;

    final prefs = context.read<SharedPreferences>();
    final auth = context.read<AuthProvider>();

    // Not signed in → never show
    if (!auth.isAuthenticated) return;

    // Already have a token → never show
    if (prefs.getString(_tokenKey) != null) return;

    // Dismissed recently → respect the cooldown
    final dismissedAt = prefs.getInt(_dismissKey);
    if (dismissedAt != null) {
      final ageDays =
          (DateTime.now().millisecondsSinceEpoch - dismissedAt) / 86400000;
      if (ageDays < _dismissDays) return;
    }

    // Already authorized or hard-denied → nothing to ask
    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      final status = settings.authorizationStatus;
      if (status == AuthorizationStatus.authorized ||
          status == AuthorizationStatus.provisional ||
          status == AuthorizationStatus.denied) {
        return;
      }
    } catch (_) {
      return;
    }

    // Delay so it doesn't pop on first paint
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() => _visible = true);
  }

  Future<void> _enable() async {
    if (_enabling) return;
    setState(() => _enabling = true);
    final messenger = ScaffoldMessenger.of(context);
    final api = context.read<ApiClient>();
    final prefs = context.read<SharedPreferences>();

    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      final status = settings.authorizationStatus;
      if (status != AuthorizationStatus.authorized &&
          status != AuthorizationStatus.provisional) {
        throw Exception('permission_denied');
      }

      // Give APNs a beat to hand over the token
      await Future.delayed(const Duration(seconds: 1));
      var token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) {
        // Retry once more — iOS can be slow
        await Future.delayed(const Duration(seconds: 2));
        token = await FirebaseMessaging.instance.getToken();
      }
      if (token == null || token.isEmpty) {
        throw Exception('no_token');
      }

      final platform = Platform.isIOS ? 'ios' : 'android';
      await api.post('/learning/push/register', data: {
        'token': token,
        'platform': platform,
      });

      await prefs.setString(_tokenKey, token);
      await prefs.setInt(
          _dismissKey, DateTime.now().millisecondsSinceEpoch);

      if (!mounted) return;
      setState(() => _visible = false);
      messenger.showSnackBar(
        SnackBar(content: Text(context.t('auto.notifications_enabled'))),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(context.t('auto.could_not_enable_notifications'))),
      );
    } finally {
      if (mounted) setState(() => _enabling = false);
    }
  }

  Future<void> _dismiss() async {
    final prefs = context.read<SharedPreferences>();
    await prefs.setInt(_dismissKey, DateTime.now().millisecondsSinceEpoch);
    if (mounted) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final c = DbColors.of(context);

    return Positioned(
      top: DbSpace.x4,
      right: DbSpace.x4,
      left: DbSpace.x4,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: AlignmentDirectional.topEnd,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: _card(c),
          ),
        ),
      ),
    );
  }

  Widget _card(DbColors c) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(DbSpace.x4),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: DbRadius.rLg,
          border: Border.all(color: c.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.primary.withValues(alpha: 0.14),
                borderRadius: DbRadius.rMd,
              ),
              child: Icon(LucideIcons.bell, size: 20, color: c.primary),
            ),
            const SizedBox(width: DbSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('auto.stay_in_the_loop'),
                    style: DbType.title.copyWith(color: c.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t('auto.get_notified_about_friend_requests_achievements_and_streak_r'),
                    style: DbType.caption.copyWith(
                        color: c.textMuted, height: 1.35),
                  ),
                  const SizedBox(height: DbSpace.x3),
                  Row(
                    children: [
                      DbButton(
                        label: _enabling ? context.t('settings.enabling') : context.t('settings.enable'),
                        size: DbButtonSize.sm,
                        onPressed: _enabling ? null : _enable,
                      ),
                      const SizedBox(width: DbSpace.x2),
                      TextButton(
                        onPressed: _enabling ? null : _dismiss,
                        style: TextButton.styleFrom(
                          foregroundColor: c.textMuted,
                          padding: const EdgeInsets.symmetric(
                              horizontal: DbSpace.x3),
                          minimumSize: const Size(0, 36),
                        ),
                        child: Text(
                          context.t('auto.not_now'),
                          style: DbType.caption.copyWith(
                            color: c.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _enabling ? null : _dismiss,
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                child: Icon(LucideIcons.x, size: 16, color: c.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
