import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

/// Single ThemeData builder. Replaces `buildAppTheme()` in app_theme.dart.
/// Latin screens get Nunito; Arabic and Kurdish get Rubik.
///
/// Reads `Localizations.localeOf(context)` at the top of the widget tree
/// (in `MaterialApp`'s `theme`/`darkTheme` callbacks) so the choice can't
/// drift per widget.
///
/// IMPORTANT: `GoogleFonts.nunitoTextTheme()` defaults to
/// `ThemeData.light().textTheme` when no base is given, which bakes in
/// near-black (`Colors.black54`/`black87`) text colors. Because
/// `ThemeData`'s constructor merges this *on top of* the brightness-aware
/// default text theme (`defaultTextTheme.merge(textTheme)`), and every
/// field in the Google Fonts theme is non-null, those black colors always
/// win — even in dark mode. Any widget relying on the ambient text theme
/// (a bare `Text('…')`, an `AppBar` title, etc.) then rendered black text
/// on a dark background. Passing the brightness-correct base
/// (`Typography.material2021().black`/`.white`) fixes that.
TextTheme _textThemeFor(String langCode, Brightness brightness) {
  if (langCode == 'ar' || langCode == 'ku') {
    // Rubik is bundled as an asset; the family is picked up automatically.
    return const TextTheme(); // inherits 'Rubik' from ThemeData.fontFamily
  }
  final base = brightness == Brightness.dark
      ? Typography.material2021().white
      : Typography.material2021().black;
  return GoogleFonts.nunitoTextTheme(base);
}

ThemeData buildDbTheme(
  Brightness brightness, {
  String langCode = 'en',
}) {
  final c = brightness == Brightness.dark ? DbColors.dark : DbColors.light;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.primaryFg,
    primaryContainer: c.primarySubtle,
    onPrimaryContainer: c.text,
    secondary: c.accent,
    onSecondary: c.accentFg,
    secondaryContainer: c.accent.withValues(alpha: 0.15),
    onSecondaryContainer: c.text,
    error: c.danger,
    onError: Colors.white,
    surface: c.surface,
    onSurface: c.text,
    surfaceContainer: c.surfaceAlt,
    surfaceContainerHighest: c.surfaceAlt,
    outline: c.border,
    outlineVariant: c.borderStrong,
    onSurfaceVariant: c.textMuted,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    // Rubik covers Latin + Arabic today. When langCode is Latin we
    // override with Nunito below.
    fontFamily: 'Rubik',
    textTheme: _textThemeFor(langCode, brightness),

    // ── AppBar ──
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: DbType.titleLg.copyWith(color: c.text),
    ),

    // ── Navigation bar (mobile bottom nav) ──
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.primarySubtle,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return DbType.label.copyWith(
          fontSize: 10.5,
          color: active ? c.primary : c.textMuted,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: active ? c.primary : c.textMuted,
        );
      }),
    ),

    // ── Filled button ──
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.primaryFg,
        disabledBackgroundColor: c.borderStrong,
        disabledForegroundColor: c.textFaint,
        textStyle: DbType.button,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
        shape: const RoundedRectangleBorder(borderRadius: DbRadius.rLg),
        elevation: 0,
      ),
    ),

    // ── Outlined button ──
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.text,
        textStyle: DbType.button,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
        shape: const RoundedRectangleBorder(borderRadius: DbRadius.rLg),
        side: BorderSide(color: c.borderStrong, width: 1.2),
      ),
    ),

    // ── Text button ──
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        textStyle: DbType.button,
        padding: const EdgeInsets.symmetric(horizontal: DbSpace.x3),
        minimumSize: const Size(0, 40),
        shape: const RoundedRectangleBorder(borderRadius: DbRadius.rMd),
      ),
    ),

    // ── Icon button ──
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.textMuted,
        minimumSize: const Size(40, 40),
        shape: const RoundedRectangleBorder(borderRadius: DbRadius.rMd),
      ),
    ),

    // ── Inputs ──
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x4, vertical: DbSpace.x4,
      ),
      hintStyle: DbType.body.copyWith(color: c.textFaint),
      border: OutlineInputBorder(
        borderRadius: DbRadius.rLg,
        borderSide: BorderSide(color: c.border, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: DbRadius.rLg,
        borderSide: BorderSide(color: c.border, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: DbRadius.rLg,
        borderSide: BorderSide(color: c.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: DbRadius.rLg,
        borderSide: BorderSide(color: c.danger, width: 1.6),
      ),
    ),

    // ── Cards ──
    cardTheme: CardThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: DbRadius.rXl,
        side: BorderSide(color: c.border),
      ),
    ),

    // ── Divider ──
    dividerTheme: DividerThemeData(
      color: c.border,
      thickness: 1,
      space: 1,
    ),

    // ── Chips ──
    chipTheme: ChipThemeData(
      backgroundColor: c.surfaceAlt,
      selectedColor: c.primarySubtle,
      side: BorderSide(color: c.border),
      labelStyle: DbType.caption.copyWith(color: c.text),
      secondaryLabelStyle: DbType.caption.copyWith(color: c.primary),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: DbSpace.x3, vertical: DbSpace.x1),
      showCheckmark: false,
    ),

    // ── Snackbar ──
    snackBarTheme: SnackBarThemeData(
      backgroundColor: brightness == Brightness.dark
          ? c.surfaceAlt
          : c.text,
      contentTextStyle: DbType.body.copyWith(
        color: brightness == Brightness.dark ? c.text : c.surface,
      ),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: DbRadius.rLg),
    ),

    // ── Dialog ──
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: DbRadius.rXl,
        side: BorderSide(color: c.border),
      ),
      titleTextStyle: DbType.titleLg.copyWith(color: c.text),
      contentTextStyle: DbType.body.copyWith(color: c.textMuted),
    ),

    // ── Bottom sheet ──
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DbRadius.xxl)),
      ),
    ),

    // ── List tile ──
    listTileTheme: ListTileThemeData(
      iconColor: c.textMuted,
      textColor: c.text,
      tileColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: DbRadius.rMd),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x4, vertical: DbSpace.x1,
      ),
      minVerticalPadding: DbSpace.x2,
    ),

    // ── Switch ──
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? c.primaryFg : c.surface),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? c.primary : c.borderStrong),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),

    // ── Progress ──
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.surfaceAlt,
      circularTrackColor: c.surfaceAlt,
    ),
  );
}
