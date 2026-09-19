import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/config/app_config.dart';
import '../../core/upload/upload_service.dart';
import '../chat/chat_avatar.dart';

class AvatarUploader extends StatefulWidget {
  const AvatarUploader({
    super.key,
    required this.currentUrl,
    required this.username,
    this.size = 90,
    this.onUploaded,
  });

  final String? currentUrl;
  final String username;
  final double size;
  final void Function(String url)? onUploaded;

  @override
  State<AvatarUploader> createState() => _AvatarUploaderState();
}

class _AvatarUploaderState extends State<AvatarUploader> {
  bool _uploading = false;
  double _progress = 0;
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
    setState(() {
      _uploading = true;
      _progress = 0;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConfig.tokenKey) ?? '';
      if (token.isEmpty) throw Exception('Not signed in');

      final res = await UploadService.upload(
        path: path,
        token: token,
        onProgress: (sent, total) {
          if (total > 0 && mounted) setState(() => _progress = sent / total);
        },
      );
      if (!res.ok || res.url == null)
        throw Exception(res.error ?? 'Upload failed');

      final api = context.read<ApiClient>();
      await api.put('/users/me', data: {'avatar': res.url});

      // Update local user JSON in prefs
      final raw = prefs.getString(AppConfig.userKey);
      if (raw != null) {
        final newRaw = raw.replaceAll(
          RegExp(r'"avatar"\s*:\s*(?:null|"[^"]*")'),
          '"avatar":"${res.url}"',
        );
        await prefs.setString(AppConfig.userKey, newRaw);
      }

      if (mounted) {
        setState(() => _preview = res.url);
        widget.onUploaded?.call(res.url!);
        _snack('Avatar updated');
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
    final url = _preview ?? widget.currentUrl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _uploading ? null : _pick,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ChatAvatar(
                name: widget.username,
                avatarUrl: url,
                size: widget.size,
              ),
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.4),
                ),
                child: _uploading
                    ? Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            value: _progress > 0 ? _progress : null,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.camera_alt,
                        color: Colors.white, size: 24),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _uploading ? null : _pick,
          child: Text(_uploading ? 'Uploading…' : 'Change photo'),
        ),
      ],
    );
  }
}
