part of 'dashboard_screen.dart';

class _ThemeItem {
  _ThemeItem({
    required this.id,
    required this.icon,
    required this.label,
  });
  final int id;
  final IconData icon;
  final String label;
}

// ═══════════════════════════════════════════════════════════════════════════
// _Avatar
// ═══════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════
// Palette — React zinc + emerald tokens
// ═══════════════════════════════════════════════════════════════════════════

/// Small pine-tinted date chip shown in the AppBar on the Today track only.
class _DateChip extends StatelessWidget {
  const _DateChip({required this.palette});
  final _Palette palette;

  String _label() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final now = DateTime.now();
    return '${days[now.weekday - 1]} · ${now.day} ${months[now.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: palette.primaryBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        _label(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
          color: palette.primaryInk,
        ),
      ),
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
    required this.primary,
    required this.primaryHover,
    required this.primaryBg,
    required this.primaryInk,
  });

  final bool isDark;
  final Color paper;
  final Color surface;
  final Color ink;
  final Color slate;
  final Color line;
  final Color primary;
  final Color primaryHover;
  final Color primaryBg;
  final Color primaryInk;

  static _Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = _Palette(
    isDark: false,
    paper: Color(0xFFF1F4F0), // Daybook paper
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF10201C), // Daybook ink
    slate: Color(0xFF5F7069), // Daybook slate
    line: Color(0xFFDDE4DF), // Daybook line
    primary: Color(0xFF2B6E63), // Daybook pine
    primaryHover: Color(0xFF1F544B),
    primaryBg: Color(0xFFDCEBE5),
    primaryInk: Color(0xFF10201C),
  );

  static const dark = _Palette(
    isDark: true,
    paper: Color(0xFF0C1311), // Daybook dark paper
    surface: Color(0xFF141C19),
    ink: Color(0xFFE8EFEA),
    slate: Color(0xFF91A39B),
    line: Color(0xFF22302B),
    primary: Color(0xFF52C2A8), // Daybook dark pine
    primaryHover: Color(0xFF3EA88F),
    primaryBg: Color(0xFF1A302B),
    primaryInk: Color(0xFFE8EFEA),
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// Helpers — kept for backward compatibility + AppBar date
// ═══════════════════════════════════════════════════════════════════════════

/// Compact date for AppBar — "Wed · 12 Sep" (matches React AppBar.jsx)

/// Long uppercase date — kept for any screen that imported it.
String daybookDateLine() {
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
  final now = DateTime.now();
  return '${days[now.weekday - 1]} · ${now.day} ${months[now.month - 1]}'
      .toUpperCase();
}

// ═══════════════════════════════════════════════════════════════════════════
// _MobileDrawer — v4
// ═══════════════════════════════════════════════════════════════════════════

/// Match React's deepest active navigation link, without marking Home active
/// alongside another top-level destination such as Body or Work.
String? _activeMenuRoute(BuildContext context, String currentRoute) {
  if (currentRoute == '/' || currentRoute == '/dashboard') {
    return '/dashboard';
  }
  String? best;
  for (final group in _navGroups(context)) {
    for (final link in group.items) {
      final path = link.route;
      if ((currentRoute == path || currentRoute.startsWith('$path/')) &&
          (best == null || path.length > best.length)) {
        best = path;
      }
    }
  }
  for (final link in _standaloneLinks(context)) {
    final path = link.route;
    if ((currentRoute == path || currentRoute.startsWith('$path/')) &&
        (best == null || path.length > best.length)) {
      best = path;
    }
  }
  return best;
}

Set<String>? _drawerOpenCache;

Future<void> _preloadDrawerOpenGroups() async {
  if (_drawerOpenCache != null) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('daybook:nav-groups');
    _drawerOpenCache ??= raw == null
        ? {'languages', 'school'}
        : (jsonDecode(raw) as List).cast<String>().toSet();
  } catch (_) {
    _drawerOpenCache ??= {'learning'};
  }
}
