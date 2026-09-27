import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/upload/upload_service.dart';
import '../db/db.dart';
import '../db/db_shimmer_loading.dart';
import '../../core/i18n/l10n.dart';

/// Small icon-button that picks a wide banner image and uploads it as the
/// user's profile cover photo. Mirrors [AvatarUploader]'s upload flow
/// (pick -> UploadService -> PUT /users/me -> update cached user JSON),
/// but is rendered as a compact overlay control meant to sit on top of a
/// banner image rather than as its own standalone avatar-style widget.
///
/// NOTE: the `cover` field on `PUT /users/me` mirrors the existing
/// `avatar` field's contract on the client. It has not been independently
/// verified against the backend — if the server doesn't yet persist a
/// `cover` key, the PUT will still "succeed" (200) but the value may not
/// stick across sessions. The upload path fails gracefully either way.
class CoverUploader extends StatefulWidget {
  const CoverUploader({
    super.key,
    required this.currentUrl,
    this.onUploaded,
  });

  final String? currentUrl;
  final void Function(String url)? onUploaded;

  @override
  State<CoverUploader> createState() => _CoverUploaderState();
}

class _CoverUploaderState extends State<CoverUploader> {
  bool _uploading = false;

  Future<void> _pick() async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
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
    final coverUpdatedMsg = context.t('auto.cover_photo_updated');
    setState(() => _uploading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConfig.tokenKey) ?? '';
      if (token.isEmpty) throw Exception(notSignedInMsg);

      final res = await UploadService.upload(path: path, token: token);
      if (!res.ok || res.url == null) {
        throw Exception(res.error ?? uploadFailedMsg);
      }

      // The route reads `cover_url`, not `cover` — sending the wrong key
      // meant every field on the request went unrecognized, so the
      // handler always fell through to "Nothing to update" and 400'd.
      await api.put('/users/me', data: {'cover_url': res.url});

      // Refresh the in-memory user so the header's cover photo updates
      // immediately — updateUser() also persists it correctly, unlike the
      // raw prefs-string patch this replaced, which never touched the
      // live AuthProvider.user the rest of the app keeps reading from for
      // the remainder of the session (the actual cause of the cover
      // photo never appearing to change).
      if (mounted) {
        final auth = context.read<AuthProvider>();
        final current = auth.user;
        if (current != null) {
          await auth.updateUser(current.copyWith(cover: res.url));
        }
      }

      if (mounted) {
        widget.onUploaded?.call(res.url!);
        _snack(coverUpdatedMsg);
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
    return Material(
      color: c.surface.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _uploading ? null : _pick,
        child: Padding(
          padding: const EdgeInsets.all(DbSpace.x2),
          child: _uploading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: DbInlineShimmer(width: 18, height: 18),
                )
              : Icon(LucideIcons.camera, size: 18, color: c.text),
        ),
      ),
    );
  }
}
