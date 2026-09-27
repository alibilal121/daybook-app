import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../db/db_shimmer_loading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/i18n/l10n.dart';
import '../../core/upload/upload_service.dart';
import '../chat/chat_avatar.dart';
import '../db/db.dart';

class AvatarUploader extends StatefulWidget {
  const AvatarUploader({
    super.key,
    required this.currentUrl,
    required this.username,
    this.size = 90,
    this.onUploaded,
    this.showChangeLabel = true,
  });

  final String? currentUrl;
  final String username;
  final double size;
  final void Function(String url)? onUploaded;

  /// Whether to show the "Change photo" text button below the avatar.
  /// Turn off when the avatar already sits in a context (e.g. a profile
  /// header overlapping a banner) where the edit badge alone is enough
  /// of an affordance and a caption below would be redundant.
  final bool showChangeLabel;

  @override
  State<AvatarUploader> createState() => _AvatarUploaderState();
}

class _AvatarUploaderState extends State<AvatarUploader> {
  bool _uploading = false;
  String? _preview;

  Future<void> _pick() async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (x == null) return;
      await _upload(x.path);
    } catch (e) {
      if (mounted) _snack('Pick failed: $e');
    }
  }

  Future<void> _upload(String path) async {
    final api = context.read<ApiClient>();
    final notSignedInMsg = context.t('auto.not_signed_in');
    final uploadFailedMsg = context.t('auto.upload_failed');
    setState(() => _uploading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConfig.tokenKey) ?? '';
      if (token.isEmpty) throw Exception(notSignedInMsg);

      final res = await UploadService.upload(path: path, token: token);
      if (!res.ok || res.url == null) {
        throw Exception(res.error ?? uploadFailedMsg);
      }

      await api.put('/users/me', data: {'avatar': res.url});

      // Refresh the in-memory user so every widget watching AuthProvider
      // (this screen's header, the app bar avatar, etc.) picks up the new
      // photo immediately — updateUser() also persists it correctly,
      // unlike the raw prefs-string patch this replaced, which never
      // touched the live AuthProvider.user still held by the rest of the
      // app for the remainder of the session.
      if (mounted) {
        final auth = context.read<AuthProvider>();
        final current = auth.user;
        if (current != null) {
          await auth.updateUser(current.copyWith(avatar: res.url));
        }
      }

      if (mounted) {
        setState(() => _preview = res.url);
        widget.onUploaded?.call(res.url!);
        _snack(context.t('profile.avatarUpdated'));
      }
    } catch (e) {
      if (mounted) _snack('Upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final url = _preview ?? widget.currentUrl;
    // Edit badge sits in the corner of the avatar circle, proportional
    // to its size, so the photo itself stays fully visible at rest —
    // only a small discoverable affordance overlaps it, not a wash.
    final badgeSize = (widget.size * 0.28).clamp(20.0, 32.0);

    // The badge hangs below the circle now instead of tucked into its
    // corner, so its own overflow past the box needs reserving here —
    // otherwise whatever a parent positions right after this widget (the
    // profile header's name, for instance) would sit on top of it.
    final badgeOverflow = badgeSize * 0.4;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.size,
          height: widget.size + badgeOverflow,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: _uploading ? null : _pick,
                child: ChatAvatar(
                  name: widget.username,
                  avatarUrl: url,
                  size: widget.size,
                ),
              ),
              Positioned(
                right: -badgeSize * 0.08,
                // Pushed clearly below/outside the circle instead of
                // tucked into its corner -- a separate, obviously
                // tappable button rather than something half-hidden
                // under the photo itself.
                bottom: 0,
                child: Material(
                  color: c.surface,
                  shape: const CircleBorder(
                    side: BorderSide(width: 1.5, color: Colors.transparent),
                  ),
                  elevation: 2,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _uploading ? null : _pick,
                    child: Container(
                      width: badgeSize,
                      height: badgeSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c.border, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: _uploading
                          ? Padding(
                              padding: const EdgeInsets.all(4),
                              child: DbInlineShimmer(
                                width: badgeSize - 8,
                                height: badgeSize - 8,
                              ),
                            )
                          : Icon(
                              LucideIcons.camera,
                              color: c.primary,
                              size: badgeSize * 0.55,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.showChangeLabel) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: _uploading ? null : _pick,
            child: Text(_uploading
                ? context.t('auto.uploading')
                : context.t('auto.change_photo')),
          ),
        ],
      ],
    );
  }
}
