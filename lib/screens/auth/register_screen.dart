import '../../widgets/db/db.dart';
import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../legal/legal_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    final strings = context.watch<LocaleProvider>().strings;
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.t('auth.register'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.t('auto.create_account'),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: strings.t('auth.username'),
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(LucideIcons.userCircle),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: strings.t('auth.email'),
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(LucideIcons.mail),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: strings.t('auth.password'),
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(LucideIcons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword
                        ? LucideIcons.eye
                        : LucideIcons.eyeOff),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: auth.isLoading
                    ? null
                    : () async {
                        final success = await auth.register(
                          _usernameController.text.trim(),
                          _emailController.text.trim(),
                          _passwordController.text.trim(),
                        );
                        if (!context.mounted) return;
                        if (success) {
                          // RegisterScreen is reached via a push on top of
                          // LoginScreen. The root AuthGate reacts to the new
                          // user and swaps to the dashboard underneath, but
                          // this pushed route stays on top and hides it.
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst);
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(strings.t('auth.failedRegister'))),
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: DbColors.of(context).primary,
                  foregroundColor: DbColors.of(context).primaryFg,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: auth.isLoading
                    ? SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(DbColors.of(context).primaryFg),
                        ),
                      )
                    : Text(strings.t('auth.register'),
                        style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 12),
              Builder(builder: (ctx) {
                final ar = Localizations.localeOf(ctx).languageCode == 'ar';
                final style = TextStyle(fontSize: 12, height: 1.6, color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.7));
                final link = style.copyWith(decoration: TextDecoration.underline, fontWeight: FontWeight.w700);
                void open(String slug) =>
                    Navigator.push(ctx, MaterialPageRoute(builder: (_) => LegalScreen(slug: slug)));
                return Text.rich(
                  TextSpan(style: style, children: [
                    TextSpan(text: ar ? 'بإنشاء حساب فإنك توافق على ' : context.t('ui.by_creating_an_account_you_agree_to_our')),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: GestureDetector(onTap: () => open('terms'), child: Text(ar ? 'شروط الاستخدام' : context.t('ui.terms_of_use'), style: link)),
                    ),
                    TextSpan(text: ar ? ' و' : context.t('ui.and')),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: GestureDetector(onTap: () => open('privacy'), child: Text(ar ? 'سياسة الخصوصية' : context.t('legal.privacy'), style: link)),
                    ),
                    const TextSpan(text: '.'),
                  ]),
                  textAlign: TextAlign.center,
                );
              }),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/login');
                },
                child: Text(strings.t('auto.already_have_an_account_login')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
