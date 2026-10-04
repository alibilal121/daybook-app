import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════
/// Daybook App Theme — single source of truth for all visual tokens
/// ═══════════════════════════════════════════════════════════════

// ── Duolingo / Daybook palette ───────────────────────────
class AppColors {
  // Primary green (Duolingo)
  static const green = Color(0xFF2B6E63);  // Daybook pine
  static const greenDark = Color(0xFF1F544B);

  // Sky blue (primary action)
  static const sky = Color(0xFF3E9AD8);
  static const skyDark = Color(0xFF2F7BB0);
  static const skyLight = Color(0xFFDCEBF7);
  static const skyBorder = Color(0xFF9CC8E5);

  // Rose (danger)
  static const rose = Color(0xFFFF4B4B);
  static const roseDark = Color(0xFFEA2B2B);
  static const roseLight = Color(0xFFFFDFE0);
  static const roseBorder = Color(0xFFFFB3B3);

  // Amber (XP / streak)
  static const amber = Color(0xFFC68014);
  static const orange = Color(0xFFFF9600);

  // Indigo (super)
  static const indigo = Color(0xFF6A4CE8);
  static const indigoDark = Color(0xFF5440C9);

  // Neutrals
  static const neutral = Color(0xFFAFAFAF);
  static const neutral200 = Color(0xFFDDE4DF);
  static const neutral300 = Color(0xFFD4D4D4);
  static const neutral400 = Color(0xFFA3A3A3);
  static const neutral500 = Color(0xFF737373);
  static const neutral600 = Color(0xFF525252);
  static const neutral700 = Color(0xFF404040);
  static const neutral900 = Color(0xFF1A1A1A);

  // Surfaces
  static const snow = Color(0xFFFFFFFF);
  static const paper = Color(0xFFF1F4F0);
  static const eel = Color(0xFF10201C);

  // Semantic (per legacy Daybook theme)
  static const pine = Color(0xFF2B6E63);
  static const violet = Color(0xFF6A4CE8);

  // Track accents
  static const trackLearn = violet;
  static const trackWork = pine;
  static const trackHealth = sky;
  static const trackMove = orange;
}

// ── Daybook native tokens (from web index.css) ─────────
class DaybookColors {
  static const paper   = Color(0xFFF1F4F0);
  static const surface = Color(0xFFFFFFFF);
  static const raised  = Color(0xFFF4F7F3);
  static const ink     = Color(0xFF10201C);
  static const slate   = Color(0xFF5F7069);
  static const mute    = Color(0xFF7A8B84);
  static const line    = Color(0xFFDDE4DF);
  static const pine    = Color(0xFF2B6E63);
  static const sky     = Color(0xFF3E9AD8);
  static const amber   = Color(0xFFC68014);
  static const violet  = Color(0xFF6A4CE8);

  static const darkPaper   = Color(0xFF0C1311);
  static const darkSurface = Color(0xFF141C19);
  static const darkRaised  = Color(0xFF1C2622);
  static const darkInk     = Color(0xFFE8EFEA);
  static const darkSlate   = Color(0xFF91A39B);
  static const darkMute    = Color(0xFF71857D);
  static const darkLine    = Color(0xFF22302B);
  static const darkPine    = Color(0xFF52C2A8);
  static const darkSky     = Color(0xFF6DB6EA);
  static const darkAmber   = Color(0xFFF0B760);
  static const darkViolet  = Color(0xFFA48FFF);
}

// ── The palette (adapts to dark mode) ────────────────────
class AppPalette {
  const AppPalette({
    required this.isDark,
    required this.paper,
    required this.surface,
    required this.ink,
    required this.slate,
    required this.line,
    required this.primary,
    required this.onPrimary,
    required this.danger,
  });
  final bool isDark;
  final Color paper;
  final Color surface;
  final Color ink;
  final Color slate;
  final Color line;
  final Color primary;
  final Color onPrimary;
  final Color danger;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = AppPalette(
    isDark: false,
    paper: Color(0xFFF1F4F0),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF10201C),
    slate: Color(0xFF5F7069),
    line: Color(0xFFDDE4DF),
    primary: AppColors.green,
    onPrimary: Colors.white,
    danger: AppColors.rose,
  );

  static const dark = AppPalette(
    isDark: true,
    paper: Color(0xFF0C1311),
    surface: Color(0xFF141C19),
    ink: Color(0xFFE8EFEA),
    slate: Color(0xFF91A39B),
    line: Color(0xFF22302B),
    primary: Color(0xFF52C2A8),
    onPrimary: Color(0xFF0F1A1C),
    danger: Color(0xFFFF7B7B),
  );

  // Aliases so existing code that used DaybookPalette keeps working
  Color get pine => primary;
  Color get onPine => onPrimary;
  Color get onAccent => onPrimary;
}

/// Alias kept for backward compatibility with older screens

// ── Typography ────────────────────────────────────────────
class AppText {
  static TextStyle wordmark(Color color, {double size = 34}) => TextStyle(
        fontSize: size,
        height: 1.0,
        fontWeight: FontWeight.w800,
        letterSpacing: size > 50 ? -2.2 : -1.2,
        color: color,
      );

  static TextStyle sectionTitle(Color color) => TextStyle(
        fontSize: 30,
        height: 1.1,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: color,
      );

  static TextStyle dateLine(Color color) => TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 2.2,
        color: color,
      );

  static TextStyle body(Color color) => TextStyle(
        fontSize: 14.5,
        height: 1.4,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static const buttonLabel = TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  static const buttonLabelBold = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.6,
  );
}

/// Alias kept for backward compatibility

// ── Material theme ────────────────────────────────────────
ThemeData buildAppTheme({required Brightness brightness}) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: p.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.green,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.green,
      onPrimary: Colors.white,
      error: AppColors.rose,
    ),
    fontFamily: 'Rubik',
    useMaterial3: true,
    appBarTheme: AppBarTheme(
      backgroundColor: p.surface,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.sky),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.sky, width: 2),
      ),
    ),
  );
}

// ── Date helper ───────────────────────────────────────────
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

// ═══════════════════════════════════════════════════════════════
// BACKWARD COMPATIBILITY ALIASES
// These let existing code use the old names while we migrate.
// ═══════════════════════════════════════════════════════════════

/// Old alias: DaybookTracks
class DaybookTracks {
  static const learn = AppColors.violet;
  static const work = AppColors.pine;
  static const health = AppColors.sky;
  static const move = AppColors.orange;
  static const amber = AppColors.amber;
  static const violet = AppColors.violet;
}

/// Old alias: DuoPalette already typedef'd above, but widgets need:
class DuoPalette {
  static const green = AppColors.green;
  static const greenDark = AppColors.greenDark;
  static const sky = AppColors.sky;
  static const skyDark = AppColors.skyDark;
  static const skyLight = AppColors.skyLight;
  static const skyBorder = AppColors.skyBorder;
  static const skyText = AppColors.sky;

  static const rose = AppColors.rose;
  static const roseDark = AppColors.roseDark;
  static const roseLight = AppColors.roseLight;
  static const roseBorder = AppColors.roseBorder;

  static const amber = AppColors.amber;
  static const orange = AppColors.orange;
  static const indigo = AppColors.indigo;
  static const indigoDark = AppColors.indigoDark;

  static const neutral = AppColors.neutral;
  static const neutral200 = AppColors.neutral200;
  static const neutral400 = AppColors.neutral400;
  static const neutral500 = AppColors.neutral500;
  static const neutral600 = AppColors.neutral600;
  static const neutral700 = AppColors.neutral700;

  static const slate200 = AppColors.neutral200;
  static const slate500 = AppColors.neutral500;
  static const slate700 = AppColors.neutral700;

  static const snow = AppColors.snow;
  static const paper = AppColors.paper;
  static const eel = AppColors.eel;

  static const pine = AppColors.pine;
  static const violet = AppColors.violet;

  static const correctBg = Color(0xFFDCFCE7);
  static const correctBorder = Color(0xFF86EFAC);
  static const correctText = Color(0xFF16A34A);
  static const wrongBg = Color(0xFFFFE4E6);
  static const wrongBorder = Color(0xFFFDA4AF);
  static const wrongText = Color(0xFFE11D48);
  static const selectedBg = Color(0xFFE0F2FE);
  static const selectedBorder = Color(0xFF7DD3FC);
  static const selectedText = Color(0xFF0EA5E9);

  static const roseText = AppColors.rose;
}

/// Alias for the old DuoButtonVariant — re-export the one from widgets
/// (defined in widgets/common/duo_button.dart)

/// Widget aliases — classes that exist under different names
class DaybookPrimaryButton extends StatelessWidget {
  final String label;
  final String? loadingLabel;
  final bool isLoading;
  final VoidCallback? onPressed;
  final Color? color;

  const DaybookPrimaryButton({
    super.key,
    required this.label,
    this.loadingLabel,
    this.isLoading = false,
    this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.green;
    return SizedBox(
      height: 50,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: c,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
      ),
    );
  }
}

class DaybookProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;

  const DaybookProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.neutral200,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(color: color ?? AppColors.green),
          ),
        ),
      ),
    );
  }
}

class DaybookPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;

  const DaybookPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: filled ? null : Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: filled ? Colors.white : color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: filled ? Colors.white : color,
            ),
          ),
        ],
      ),
    );
  }
}

class DaybookCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  const DaybookCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.line),
      ),
      child: child,
    );
  }
}

class DaybookPage extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final bool scrollable;
  final EdgeInsets? padding;

  const DaybookPage({
    super.key,
    required this.child,
    this.maxWidth = 1100,
    this.scrollable = true,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final content = Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Padding(
                  padding: padding ??
                      EdgeInsets.symmetric(
                        horizontal: wide ? 40 : 24,
                        vertical: wide ? 32 : 24,
                      ),
                  child: child,
                ),
              ),
            );
            return scrollable ? SingleChildScrollView(child: content) : content;
          },
        ),
      ),
    );
  }
}

/// Old alias: DaybookText
class DaybookText {
  static TextStyle wordmark(Color color, {double size = 34}) =>
      AppText.wordmark(color, size: size);
  static TextStyle sectionTitle(Color color) => AppText.sectionTitle(color);
  static TextStyle dateLine(Color color) => AppText.dateLine(color);
  static TextStyle body(Color color) => AppText.body(color);
  static const buttonLabel = AppText.buttonLabel;
  static const buttonLabelBold = AppText.buttonLabelBold;
}

/// Old alias: DaybookPalette (now aliased via `AppPalette`)
typedef DaybookPalette = AppPalette;
