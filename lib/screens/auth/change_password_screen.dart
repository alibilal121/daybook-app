import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/config/app_config.dart';

/// Change the password of the signed-in account: current password + new password.
/// Other devices are signed out by the server; this device receives a fresh token.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _show = false;
  String _error = '';

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _repeat.dispose();
    super.dispose();
  }

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _error = '');
    if (_current.text.isEmpty) return;
    if (_new.text.length < 6) {
      setState(() => _error = _t('Use at least 6 characters.', 'استخدم 6 أحرف على الأقل.'));
      return;
    }
    if (_new.text != _repeat.text) {
      setState(() => _error = _t('The two passwords do not match.', 'كلمتا المرور غير متطابقتين.'));
      return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      final api = context.read<ApiClient>();
      final prefs = context.read<SharedPreferences>();
      final res = await api.post('/users/me/change-password',
          data: {'current_password': _current.text, 'new_password': _new.text});
      final token = res.data is Map ? res.data['token']?.toString() : null;
      if (token != null && token.isNotEmpty) await prefs.setString(AppConfig.tokenKey, token);
      messenger.showSnackBar(SnackBar(content: Text(_t('Password changed.', 'تم تغيير كلمة المرور.'))));
      nav.pop();
    } catch (e) {
      final code = e is ApiException ? e.code : null;
      if (!mounted) return;
      setState(() {
        _error = code == 'WRONG_PASSWORD'
            ? _t('The current password is wrong.', 'كلمة المرور الحالية غير صحيحة.')
            : code == 'SAME_PASSWORD'
                ? _t('The new password must be different.', 'يجب أن تختلف كلمة المرور الجديدة.')
                : code == 'NO_PASSWORD'
                    ? _t('This account signs in with Google or Apple and has no password. Use "Forgot password" to set one.',
                        'هذا الحساب يسجّل الدخول عبر Google أو Apple وليس له كلمة مرور. استخدم «نسيت كلمة المرور» لإنشاء واحدة.')
                    : _t('Something went wrong. Please try again.', 'حدث خطأ. حاول مرة أخرى.');
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, {TextInputAction? action}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: !_show,
          textInputAction: action ?? TextInputAction.next,
          autofillHints: const [AutofillHints.password],
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_t('Change password', 'تغيير كلمة المرور'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(_t('Enter your current password, then the new one. Other devices will be signed out.',
                'أدخل كلمة المرور الحالية ثم الجديدة. سيتم تسجيل الخروج من الأجهزة الأخرى.')),
            const SizedBox(height: 16),
            _field(_current, _t('Current password', 'كلمة المرور الحالية')),
            _field(_new, _t('New password', 'كلمة المرور الجديدة')),
            _field(_repeat, _t('Repeat the new password', 'أعد كتابة كلمة المرور الجديدة'), action: TextInputAction.done),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _show,
              onChanged: (v) => setState(() => _show = v ?? false),
              title: Text(_t('Show passwords', 'إظهار كلمات المرور')),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_error, style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700)),
              ),
            const SizedBox(height: 8),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(_t('Save password', 'حفظ كلمة المرور'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/forgot-password'),
              child: Text(_t('Forgot your current password?', 'نسيت كلمة المرور الحالية؟')),
            ),
          ],
        ),
      ),
    );
  }
}
