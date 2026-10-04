import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/i18n/l10n.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/auth/social_buttons.dart';
import 'two_fa_challenge_sheet.dart';

/// Daybook — sign in. Responsive across phone, tablet, web and desktop.
///
/// Layout switches on available width, not platform, so a resized browser
/// window behaves the same as a device of that size.
///   < 900   single centered column
///   >= 900  two panes: the day strip on a page at left, the form at right
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  late final AnimationController _intro;
  bool _introStarted = false;

  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_introStarted) return;
    _introStarted = true;
    if (MediaQuery.of(context).disableAnimations) {
      _intro.value = 1.0;
    } else {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Translate [key], guarding against the raw-key-as-text fallback for
  /// strings (like visible errors) where that would look bad before the
  /// backend has a translation for it.
  String _tf(AppStrings strings, String key, String fallback) =>
      strings.has(key) ? strings.t(key) : fallback;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final strings = context.read<LocaleProvider>().strings;

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty) {
      setState(() => _error = _tf(strings, 'auth.enterEmail',
          'Enter the email you signed up with.'));
      _emailFocus.requestFocus();
      return;
    }
    if (password.isEmpty) {
      setState(() => _error =
          _tf(strings, 'auth.enterPassword', 'Enter your password.'));
      _passwordFocus.requestFocus();
      return;
    }

    setState(() => _error = null);

    final auth = context.read<AuthProvider>();
    final success = await auth.login(email, password);
    if (!mounted) return;

    // Server-side credentials accepted — the root AuthGate reactively swaps
    // to the dashboard, but only for the widget at the bottom of the
    // navigator stack. If this LoginScreen was reached via a push (e.g.
    // from the "already have an account?" link on RegisterScreen), that
    // pushed route stays on top and hides it — pop back to the root so the
    // swap is actually visible.
    if (success) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    // Did the server require 2FA?
    if (auth.pending2FAToken != null) {
      final verified = await showTwoFAChallenge(context);
      if (!mounted) return;
      if (!verified) auth.cancel2FA();
      return;
    }

    // Real credential failure.
    setState(() => _error = _tf(
        strings,
        'auth.invalidCredentials',
        "That email and password don't match. Check them and try again."));
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final strings = context.watch<LocaleProvider>().strings;
    final isRtl = context.watch<LocaleProvider>().isRtl;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.isDark
          ? SystemUiOverlayStyle.light
              .copyWith(statusBarColor: Colors.transparent)
          : SystemUiOverlayStyle.dark
              .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: p.paper,
        body: Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              return wide
                  ? _wideLayout(p, strings)
                  : _compactLayout(p, strings);
            },
          ),
        ),
      ),
    );
  }

  // ── Phone / narrow window ────────────────────────────────────────────────
  Widget _compactLayout(_Palette p, AppStrings strings) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 60),
            child: Align(
              alignment: Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Reveal(
                      parent: _intro,
                      begin: 0.00,
                      end: 0.45,
                      child: _Masthead(
                        palette: p,
                        wordmarkSize: 46,
                        wordmark: strings.t('auto.daybook'),
                      ),
                    ),
                    const SizedBox(height: 28),
                    _Reveal(
                      parent: _intro,
                      begin: 0.08,
                      end: 0.50,
                      child: _DayStrip(parent: _intro, palette: p),
                    ),
                    const SizedBox(height: 30),
                    _Reveal(
                      parent: _intro,
                      begin: 0.34,
                      end: 0.80,
                      child: Text(
                        strings.t('auth.signInTagline'),
                        style: TextStyle(
                            fontSize: 15, height: 1.4, color: p.slate),
                      ),
                    ),
                    const SizedBox(height: 26),
                    _Reveal(
                      parent: _intro,
                      begin: 0.40,
                      end: 0.92,
                      child: _buildForm(p, strings),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Tablet / web / desktop ───────────────────────────────────────────────
  Widget _wideLayout(_Palette p, AppStrings strings) {
    return Row(
      children: [
        // The page: brand panel, given room to breathe.
        Expanded(
          flex: 6,
          child: Container(
            color: p.surface,
            padding: const EdgeInsets.symmetric(horizontal: 72, vertical: 56),
            child: Align(
              // Direction-aware: hugs the divider next to the form panel,
              // whichever physical side that lands on for LTR vs RTL.
              alignment: AlignmentDirectional.centerEnd,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Reveal(
                      parent: _intro,
                      begin: 0.00,
                      end: 0.45,
                      child: _Masthead(
                        palette: p,
                        wordmarkSize: 60,
                        wordmark: strings.t('auto.daybook'),
                      ),
                    ),
                    const SizedBox(height: 44),
                    _Reveal(
                      parent: _intro,
                      begin: 0.08,
                      end: 0.55,
                      child: _DayStrip(
                        parent: _intro,
                        palette: p,
                        rowGap: 19,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(width: 1, color: p.line),
        // The form.
        Expanded(
          flex: 5,
          child: Container(
            color: p.paper,
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 56, vertical: 48),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 372),
                  child: _Reveal(
                    parent: _intro,
                    begin: 0.30,
                    end: 0.92,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          strings.t('auth.signInTagline'),
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildForm(p, strings),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Shared form ──────────────────────────────────────────────────────────
  Widget _buildForm(_Palette p, AppStrings strings) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return AutofillGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _emailController,
            focusNode: _emailFocus,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            style: TextStyle(fontSize: 16, color: p.ink),
            cursorColor: p.pine,
            decoration: _fieldDecoration(p, strings.t('auth.email')),
            onSubmitted: (_) => _passwordFocus.requestFocus(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _passwordController,
            focusNode: _passwordFocus,
            enabled: !isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            style: TextStyle(fontSize: 16, color: p.ink),
            cursorColor: p.pine,
            decoration: _fieldDecoration(p, strings.t('auth.password')).copyWith(
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? strings.t('auth.showPassword')
                    : strings.t('auth.hidePassword'),
                icon: Icon(
                  _obscurePassword
                      ? LucideIcons.eye
                      : LucideIcons.eyeOff,
                  size: 20,
                  color: p.slate,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            onSubmitted: (_) => isLoading ? null : _submit(),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _ErrorNote(message: _error!, palette: p),
                  ),
          ),
          const SizedBox(height: 22),
          _PrimaryButton(
            label: strings.t('auth.signInCta'),
            loadingLabel: strings.t('auth.signingIn'),
            isLoading: isLoading,
            palette: p,
            onPressed: isLoading ? null : _submit,
          ),
          const SizedBox(height: 8),
          SocialButtons(
            onSuccess: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  strings.t('auth.newHere'),
                  style: TextStyle(fontSize: 14.5, color: p.slate),
                ),
              ),
              TextButton(
                onPressed: isLoading
                    ? null
                    : () => Navigator.pushNamed(context, '/register'),
                style: TextButton.styleFrom(
                  foregroundColor: p.pine,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  minimumSize: const Size(0, 44),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  strings.t('auth.createAccountCta'),
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(_Palette p, String label) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      labelStyle: TextStyle(fontSize: 15.5, color: p.slate),
      floatingLabelStyle: TextStyle(
        fontSize: 13,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w600,
        color: p.pine,
      ),
      border: border(p.line, 1),
      enabledBorder: border(p.line, 1),
      disabledBorder: border(p.line, 1),
      focusedBorder: border(p.pine, 1.6),
      hoverColor: p.pine.withValues(alpha: 0.03),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

String daybookDateLine([bool arabic = false]) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  const daysAr = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  const monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final now = DateTime.now();
  if (arabic) {
    return '${daysAr[now.weekday - 1]} · ${now.day} ${monthsAr[now.month - 1]}';
  }
  return '${days[now.weekday - 1]} · ${now.day} ${months[now.month - 1]}'
      .toUpperCase();
}

class _Masthead extends StatelessWidget {
  const _Masthead({
    required this.palette,
    required this.wordmarkSize,
    required this.wordmark,
  });

  final _Palette palette;
  final double wordmarkSize;
  final String wordmark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          daybookDateLine(Localizations.localeOf(context).languageCode == 'ar'),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 2.2,
            color: palette.slate,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          wordmark,
          style: TextStyle(
            fontSize: wordmarkSize,
            height: 1.0,
            fontWeight: FontWeight.w800,
            letterSpacing: wordmarkSize > 50 ? -2.2 : -1.6,
            color: palette.ink,
          ),
        ),
      ],
    );
  }
}

class _Track {
  const _Track(this.label, this.color);
  final String label;
  final Color color;
}

const _tracks = <_Track>[
  _Track('Learn', Color(0xFF7A5AF8)),
  _Track('Work', Color(0xFF2B6E63)),
  _Track('Health', Color(0xFF3E9AD8)),
  _Track('Move', Color(0xFFE8A33D)),
];

class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.parent,
    required this.palette,
    this.rowGap = 15,
  });

  final Animation<double> parent;
  final _Palette palette;
  final double rowGap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.t('auto.daybook_tracks_learn_work_health_move'),
      excludeSemantics: true,
      child: Column(
        children: List.generate(_tracks.length, (i) {
          final track = _tracks[i];
          final curve = CurvedAnimation(
            parent: parent,
            curve: Interval(
              (0.14 + i * 0.09).clamp(0.0, 1.0),
              (0.62 + i * 0.09).clamp(0.0, 1.0),
              curve: Curves.easeOutCubic,
            ),
          );

          return Padding(
            padding:
                EdgeInsets.only(bottom: i == _tracks.length - 1 ? 0 : rowGap),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration:
                      BoxDecoration(color: track.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 11),
                SizedBox(
                  width: 66,
                  child: Text(
                    track.label.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.6,
                      color: palette.slate,
                    ),
                  ),
                ),
                Expanded(
                  child: AnimatedBuilder(
                    animation: curve,
                    builder: (context, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: curve.value.clamp(0.0, 1.0),
                      child: Container(height: 1, color: palette.line),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.loadingLabel,
    required this.isLoading,
    required this.palette,
    required this.onPressed,
  });

  final String label;
  final String loadingLabel;
  final bool isLoading;
  final _Palette palette;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: isLoading
            ? const []
            : [
                BoxShadow(
                  color: palette.pine
                      .withValues(alpha: palette.isDark ? 0.30 : 0.26),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: SizedBox(
        height: 56,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: palette.pine,
            foregroundColor: palette.onPine,
            disabledBackgroundColor: palette.pine.withValues(alpha: 0.55),
            disabledForegroundColor: palette.onPine.withValues(alpha: 0.85),
            // Hover and focus overlays — only ever visible on web/desktop.
            overlayColor: Colors.white.withValues(alpha: 0.12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: isLoading
                ? Row(
                    key: const ValueKey('loading'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(palette.onPine),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        loadingLabel,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  )
                : Text(
                    label,
                    key: const ValueKey('label'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message, required this.palette});

  final String message;
  final _Palette palette;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: palette.danger.withValues(alpha: palette.isDark ? 0.14 : 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.danger.withValues(alpha: 0.32)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.alertCircle, size: 18, color: palette.danger),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                    fontSize: 13.5, height: 1.35, color: palette.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.parent,
    required this.begin,
    required this.end,
    required this.child,
  });

  final Animation<double> parent;
  final double begin;
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: parent,
      child: child,
      builder: (context, inner) {
        final t = Interval(begin, end, curve: Curves.easeOutCubic)
            .transform(parent.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 14),
            child: inner,
          ),
        );
      },
    );
  }
}

class _Palette {
  const _Palette({
    required this.isDark,
    required this.paper,
    required this.surface,
    required this.ink,
    required this.slate,
    required this.line,
    required this.pine,
    required this.onPine,
    required this.danger,
  });

  final bool isDark;
  final Color paper;
  final Color surface;
  final Color ink;
  final Color slate;
  final Color line;
  final Color pine;
  final Color onPine;
  final Color danger;

  static _Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = _Palette(
    isDark: false,
    paper: Color(0xFFF2F5F1),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF10201C),
    slate: Color(0xFF6B7C76),
    line: Color(0xFFDCE4DE),
    pine: Color(0xFF2B6E63),
    onPine: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
  );

  static const dark = _Palette(
    isDark: true,
    paper: Color(0xFF0D1614),
    surface: Color(0xFF14211E),
    ink: Color(0xFFE8EFEA),
    slate: Color(0xFF8FA39C),
    line: Color(0xFF27352F),
    pine: Color(0xFF4FA593),
    onPine: Color(0xFF06201B),
    danger: Color(0xFFF2B8B5),
  );
}
