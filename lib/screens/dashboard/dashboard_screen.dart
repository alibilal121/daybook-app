import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform, setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import '../../widgets/db/db.dart';
import '../../widgets/brand/brand.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';
import '../../core/config/app_config.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/i18n/l10n.dart';
import '../../core/auth/auth_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/learning_provider.dart';

import '../../widgets/notifications/notification_bell.dart';
import '../../widgets/notifications/push_prompt.dart';
import '../../widgets/account/delete_account_banner.dart';
import '../../features/school/screens/school_home_screen.dart';
import '../chat/chat_list_screen.dart';
import '../learning/courses_screen.dart';
import '../profile/profile_screen.dart';
import '../legal/legal_screen.dart';
import 'body_tab.dart';
import 'ledger_tab.dart';
import 'today_tab.dart';
import 'widgets_tab.dart';
import 'work_tab.dart';
import '../learning/vocab_review_screen.dart';
import '../../widgets/support/support_fab.dart' show showSupportSheet;

/// Lets a screen pushed on top of the shell (e.g. the language/course
/// picker) ask the already-mounted [DashboardScreen] to switch tabs once
/// it pops back into view, without a nested navigator or a GlobalKey.
/// Set the route, then pop back to the shell; [_DashboardScreenState]
/// consumes it and resets it to null.
final ValueNotifier<String?> dashboardTabRequest = ValueNotifier<String?>(null);

Future<void> _confirmSidebarLogout(BuildContext context,
    {bool drawer = false}) async {
  final auth = context.read<AuthProvider>();
  final navigator = Navigator.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(context.t('auto.sign_out')),
      content: Text(context.t('auto.you_will_need_to_log_in_again')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(context.t('common.cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: DbColors.of(dialogContext).danger,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(context.t('nav.signout')),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  // Pop any pushed screens back to AuthGate, rather than pushing a login
  // route that would bypass the auth listener.
  if (drawer && navigator.canPop()) navigator.pop();
  await auth.logout();
  if (context.mounted) navigator.popUntil((route) => route.isFirst);
}

// ═══════════════════════════════════════════════════════════════════════════
// Nav data — mirrors React Sidebar.jsx + MobileNav.jsx 1:1
// ═══════════════════════════════════════════════════════════════════════════

class _NavLink {
  _NavLink({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
}

// ── Navigation model (mirrors React navModel.js) ──────────────────────────

class _NavGroup {
  _NavGroup({
    required this.id,
    required this.label,
    required this.icon,
    required this.items,
  });
  final String id;
  final String label;
  final IconData icon;
  final List<_NavLink> items;
}

/// Translation with an English fallback for keys added after the last
/// translations import (see erydu-api scripts/add-i18n-platform-refactor.js).
const _menuArabic = <String, String>{
  'nav.coherent.home': 'الرئيسية',
  'nav.coherent.languages': 'اللغات',
  'nav.coherent.school': 'المدرسة',
  'nav.coherent.courses': 'الدورات',
  'nav.coherent.subjects': 'المواد الدراسية',
  'nav.coherent.wordReview': 'مراجعة الكلمات',
  'nav.coherent.listening': 'الاستماع',
  'nav.coherent.vocabulary': 'المفردات',
  'nav.coherent.stories': 'القصص',
  'nav.coherent.exercises': 'التمارين',
  'nav.coherent.speaking': 'المحادثة',
  'nav.coherent.roleplay': 'تمثيل الأدوار',
  'nav.coherent.matching': 'المطابقة',
  'nav.coherent.radio': 'الراديو',
  'nav.coherent.challenges': 'التحديات',
  'nav.coherent.lessonReview': 'مراجعة الدروس',
  'nav.coherent.practiceExams': 'الامتحانات التجريبية',
  'nav.coherent.mastery': 'إتقان المواد',
  'nav.coherent.play': 'الألعاب',
  'nav.coherent.adventure': 'المغامرة',
  'nav.coherent.adventureQuests': 'مهام المغامرة',
  'nav.coherent.inventory': 'حقيبة الأدوات',
  'nav.coherent.passport': 'جواز السفر',
  'nav.coherent.progress': 'التقدّم',
  'nav.coherent.dailyQuests': 'المهام اليومية',
  'nav.coherent.achievements': 'الإنجازات',
  'nav.coherent.leaderboard': 'التصنيفات',
  'nav.coherent.shop': 'المتجر',
  'nav.coherent.life': 'الحياة اليومية',
  'nav.coherent.health': 'الصحة',
  'nav.coherent.finances': 'المالية',
  'nav.coherent.work': 'العمل',
  'nav.coherent.people': 'التواصل الاجتماعي',
  'nav.coherent.community': 'المجتمع',
  'nav.coherent.friends': 'الأصدقاء',
  'nav.coherent.feed': 'آخر النشاطات',
  'nav.coherent.library': 'المكتبة',
  'nav.myBooksFiles': 'كتبي وملفاتي',
  'nav.marketplace': 'المتجر',
  'nav.coherent.messages': 'الرسائل',
  'nav.coherent.account': 'الحساب',
  'nav.coherent.settings': 'الإعدادات',
  'nav.pro': 'إريدو برو',
};

String _tr(BuildContext context, String key, String fallback) {
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  // Navigation-specific labels are bundled locally. Resolve them before
  // asking the remote dictionary to avoid missing-key logs during rebuilds.
  if (isArabic && _menuArabic.containsKey(key)) {
    return _menuArabic[key]!;
  }
  // Do not look up labels known to be absent from the backend.
  if (key == 'nav.myBooksFiles') {
    return isArabic ? 'كتبي وملفاتي' : fallback;
  }
  final v = context.t(key);
  return v != key && v.trim().isNotEmpty ? v : fallback;
}

_NavLink _link(String label, IconData icon, String route) =>
    _NavLink(label: label, icon: icon, activeIcon: icon, route: route);

// Kept 1:1 with React components/dashboard/navModel.js.
// Rules: no item reuses its group's icon, no two items share an icon, and
// every destination appears once. Folded-in routes (/school/review,
// /practice/mistakes, /learn/review) still resolve — see app.dart.
List<_NavGroup> _navGroups(BuildContext context) => [
  _NavGroup(
    id: 'languages',
    label: _tr(context, 'nav.coherent.languages', 'Languages'),
    icon: LucideIcons.library,
    items: [
      _link(_tr(context, 'nav.coherent.courses', 'Courses'),
          LucideIcons.bookOpen, '/learn'),
      _link(_tr(context, 'nav.coherent.wordReview', 'Word review'),
          LucideIcons.rotateCcw, '/review'),
      _link(_tr(context, 'nav.coherent.listening', 'Listening'),
          LucideIcons.ear, '/learn/hear-it'),
      _link(_tr(context, 'nav.coherent.vocabulary', 'Vocabulary'),
          LucideIcons.languages, '/learn/vocabulary'),
      _link(_tr(context, 'nav.coherent.stories', 'Stories'),
          LucideIcons.bookMarked, '/learn/stories'),
      _link(_tr(context, 'nav.coherent.speaking', 'Speaking'),
          LucideIcons.mic, '/practice/speaking'),
      _link(_tr(context, 'nav.coherent.roleplay', 'Roleplay scenarios'),
          LucideIcons.drama, '/practice/roleplay'),
      _link(_tr(context, 'nav.coherent.matching', 'Matching'),
          LucideIcons.shuffle, '/practice/match'),
      _link(_tr(context, 'nav.coherent.radio', 'Radio'), LucideIcons.radio,
          '/practice/radio'),
      _link(_tr(context, 'nav.coherent.challenges', 'Challenges'),
          LucideIcons.flag, '/practice/quests'),
    ],
  ),
  _NavGroup(
    id: 'school',
    label: _tr(context, 'nav.coherent.school', 'School'),
    icon: LucideIcons.graduationCap,
    items: [
      _link(_tr(context, 'nav.coherent.subjects', 'Subjects'),
          LucideIcons.bookOpenCheck, '/school'),
      _link(_tr(context, 'nav.coherent.lessonReview', 'Lesson review'),
          LucideIcons.rotateCcw, '/school/review'),
      _link(_tr(context, 'nav.coherent.practiceExams', 'Practice exams'),
          LucideIcons.clipboardList, '/school/mock-exams'),
      _link(_tr(context, 'nav.coherent.mastery', 'Subject mastery'),
          LucideIcons.target, '/school/mastery'),
    ],
  ),
  _NavGroup(
    id: 'library',
    label: _tr(context, 'nav.coherent.library', 'Library'),
    icon: LucideIcons.library,
    items: [
      _link(_tr(context, 'nav.marketplace', 'Marketplace'),
          LucideIcons.store, '/marketplace/books'),
      _link(_tr(context, 'nav.myBooksFiles', 'My Books & Files'),
          LucideIcons.folderOpen, '/marketplace/library'),
    ],
  ),
  _NavGroup(
    id: 'play',
    label: _tr(context, 'nav.coherent.play', 'Games'),
    icon: LucideIcons.gamepad2,
    items: [
      _link(_tr(context, 'nav.coherent.adventure', 'Adventure'),
          LucideIcons.compass, '/adventure'),
      _link(
          _tr(context, 'nav.coherent.adventureQuests', 'Adventure quests'),
          LucideIcons.swords,
          '/adventure/quests'),
      _link(_tr(context, 'nav.coherent.inventory', 'Backpack'),
          LucideIcons.backpack, '/adventure/inventory'),
      _link(_tr(context, 'nav.coherent.passport', 'Travel passport'),
          LucideIcons.stamp, '/adventure/passport'),
    ],
  ),
  _NavGroup(
    id: 'progress',
    label: _tr(context, 'nav.coherent.progress', 'Progress'),
    icon: LucideIcons.trendingUp,
    items: [
      _link(_tr(context, 'nav.coherent.dailyQuests', 'Daily tasks'),
          LucideIcons.listChecks, '/gamification/quests'),
      _link(_tr(context, 'nav.coherent.achievements', 'Achievements'),
          LucideIcons.medal, '/learn/achievements'),
      _link(_tr(context, 'nav.coherent.leaderboard', 'Rankings'),
          LucideIcons.trophy, '/gamification/leaderboard'),
      _link(_tr(context, 'nav.coherent.shop', 'Shop'), LucideIcons.gem,
          '/gamification/shop'),
    ],
  ),
  _NavGroup(
    id: 'life',
    label: _tr(context, 'nav.coherent.life', 'Daily life'),
    icon: LucideIcons.layoutGrid,
    items: [
      _link(_tr(context, 'nav.coherent.health', 'Health'),
          LucideIcons.heartPulse, '/body'),
      _link(_tr(context, 'nav.coherent.finances', 'Finances'),
          LucideIcons.wallet, '/ledger'),
      _link(_tr(context, 'nav.coherent.work', 'Work'),
          LucideIcons.briefcase, '/work'),
    ],
  ),
  _NavGroup(
    id: 'people',
    label: _tr(context, 'nav.coherent.people', 'Social'),
    icon: LucideIcons.users,
    items: [
      _link(_tr(context, 'nav.coherent.community', 'Community'),
          LucideIcons.heartHandshake, '/social'),
      _link(_tr(context, 'nav.coherent.friends', 'Friends'),
          LucideIcons.userPlus, '/social/friends'),
      _link(_tr(context, 'nav.coherent.feed', 'Activity feed'),
          LucideIcons.rss, '/social/feed'),
    ],
  ),
];

List<_NavLink> _standaloneLinks(BuildContext context) => [
  _NavLink(
      label: _tr(context, 'nav.pro', 'Erydu Pro'),
      icon: LucideIcons.crown,
      activeIcon: LucideIcons.crown,
      route: '/pro'),
  _NavLink(
      label: _tr(context, 'nav.coherent.messages', 'Messages'),
      icon: LucideIcons.messageCircle,
      activeIcon: LucideIcons.messageCircle,
      route: '/chat'),
  _NavLink(
      label: _tr(context, 'nav.coherent.account', 'Account'),
      icon: LucideIcons.userCircle,
      activeIcon: LucideIcons.userCircle,
      route: '/profile'),
  _NavLink(
      label: _tr(context, 'nav.coherent.settings', 'Settings'),
      icon: LucideIcons.settings,
      activeIcon: LucideIcons.settings,
      route: '/settings'),
];

/// Routes that live inside the persistent dashboard shell (sidebar/appbar/
/// bottomnav stay mounted, only the body swaps) rather than being pushed as
/// a separate screen. Shared by the desktop `_Sidebar` and the mobile
/// `_MobileDrawer` so both navigate identically — a route must always
/// resolve to the same content regardless of which one triggered it.
const _shellSections = <String>{
  '/learn',
  '/school',
  '/review',
  '/chat',
  '/profile',
  '/body',
  '/ledger',
  '/work',
  '/widgets',
  '/dashboard',
};

List<_NavLink> _legalLinks(BuildContext context) => [
  _NavLink(
      label: context.t('legal.privacy'),
      icon: LucideIcons.shieldCheck,
      activeIcon: LucideIcons.shieldCheck,
      route: '/legal/privacy'),
  _NavLink(
      label: context.t('legal.terms'),
      icon: LucideIcons.fileText,
      activeIcon: LucideIcons.fileText,
      route: '/legal/terms'),
  _NavLink(
      label: context.t('legal.cookies'),
      icon: LucideIcons.cookie,
      activeIcon: LucideIcons.cookie,
      route: '/legal/cookies'),
];

List<_NavLink> _mobileTabs(BuildContext context) => [
  _NavLink(
    label: context.t('nav.home'),
    icon: LucideIcons.calendar,
    activeIcon: LucideIcons.calendarCheck,
    route: '/dashboard',
  ),
  _NavLink(
    label: _tr(context, 'nav.coherent.languages', 'Languages'),
    icon: LucideIcons.bookOpen,
    activeIcon: LucideIcons.bookOpen,
    route: '/learn',
  ),
  _NavLink(
    label: context.t('nav.school'),
    icon: LucideIcons.graduationCap,
    activeIcon: LucideIcons.graduationCap,
    route: '/school',
  ),
  _NavLink(
    label: context.t('nav.chat'),
    icon: LucideIcons.messageCircle,
    activeIcon: LucideIcons.messageCircle,
    route: '/chat',
  ),
  _NavLink(
    label: context.t('auto.you'),
    icon: LucideIcons.userCircle,
    activeIcon: LucideIcons.userCircle,
    route: '/profile',
  ),
];

// ═══════════════════════════════════════════════════════════════════════════
// DashboardScreen — app shell
// ═══════════════════════════════════════════════════════════════════════════

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Routes that should hide the shell chrome — mirrors React AppShell.jsx
  static const _fullscreenAlways = <String>[
    '/school/lessons/',
    '/school/mock-exams/',
    '/adventure',
  ];
  static const _fullscreenMobileOnly = <String>['/practice/match'];

  bool _shouldHideChrome(BuildContext context) {
    final name = ModalRoute.of(context)?.settings.name ?? '';
    if (name.isEmpty) return false;
    for (final prefix in _fullscreenAlways) {
      if (name.startsWith(prefix)) return true;
    }
    if (_isTouchPlatform) {
      for (final prefix in _fullscreenMobileOnly) {
        if (name == prefix || name.startsWith('$prefix/')) return true;
      }
    }
    return false;
  }

  String _currentRoute = '/dashboard';
  bool _sidebarExpanded = true;

  static const _railBreakpoint = 900.0;
  static const _expandedBreakpoint = 1180.0;

  @override
  void initState() {
    super.initState();
    dashboardTabRequest.addListener(_onTabRequest);
    _preloadDrawerOpenGroups();
  }

  @override
  void dispose() {
    dashboardTabRequest.removeListener(_onTabRequest);
    super.dispose();
  }

  void _onTabRequest() {
    final route = dashboardTabRequest.value;
    if (route == null) return;
    dashboardTabRequest.value = null;
    _selectRoute(route);
  }

  bool get _isTouchPlatform =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.android);

  int get _selectedTrackIndex {
    switch (_currentRoute) {
      case '/body':
        return 1;
      case '/ledger':
        return 2;
      case '/work':
        return 3;
      case '/widgets':
        return 4;
      default:
        return 0;
    }
  }

  void _selectRoute(String route) {
    if (_isTouchPlatform) HapticFeedback.selectionClick();
    if (_fullscreenAlways.any((p) => route == p || route.startsWith('$p/'))) {
      Navigator.pushNamed(context, route);
      return;
    }
    setState(() => _currentRoute = route);
  }

  /// Navigation for links inside tab content (e.g. TodayTab's quick links).
  /// Shell sections swap in-shell (keeps the app bar / bottom nav); anything
  /// else pushes fullscreen, same rule `_DrawerRow`/`_Sidebar` already use.
  void _navigateFromContent(String route) {
    if (_shellSections.contains(route)) {
      _selectRoute(route);
    } else {
      Navigator.pushNamed(context, route);
    }
  }

  Widget get _tabStack => IndexedStack(
    index: _selectedTrackIndex,
    children: [
      TodayTab(onNavigate: _navigateFromContent),
      const BodyTab(),
      const LedgerTab(),
      const WorkTab(),
      const WidgetsTab(),
    ],
  );

  /// Which body to render for a given route — mirrors React's `<Outlet />`.
  /// Top-level sections stay inside the shell (sidebar + appbar + bottomnav).
  /// Deeper routes (chat thread, course detail, etc.) still push fullscreen.
  Widget _bodyForRoute(String route) {
    switch (route) {
      case '/dashboard':
        return _tabStack;
      case '/body':
      case '/ledger':
      case '/work':
      case '/widgets':
        return _tabStack;
      case '/learn':
        return const CoursesScreen();
      case '/school':
        return const SchoolHomeScreen();
      case '/review':
        return const VocabReviewPanel();
      case '/chat':
        return const ChatListScreen();
      case '/profile':
        return const ProfileScreen();
      default:
        return _tabStack;
    }
  }

  /// Label for the AppBar — matches the sidebar/bottomnav label for the route.
  String get _routeTitle {
    switch (_currentRoute) {
      case '/dashboard':
        return context.t('nav.home');
      case '/body':
        return context.t('page.body');
      case '/ledger':
        return context.t('page.ledger');
      case '/work':
        return context.t('page.work');
      case '/widgets':
        return context.t('page.widgets');
      case '/learn':
        return context.t('page.learn');
      case '/school':
        return context.t('nav.school');
      case '/review':
        return context.t('page.review');
      case '/chat':
        return context.t('chat.title');
      case '/profile':
        return context.t('page.profile');
      default:
        return 'Erydu';
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);

    // Some routes (lesson viewer, exam, adventure) render fullscreen
    if (_shouldHideChrome(context)) {
      return Scaffold(
        backgroundColor: p.paper,
        body: _tabStack,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Never switch a rotated phone to the separate desktop sidebar.
          // Keep the existing animated mobile drawer in every orientation.
          final wide =
              !_isTouchPlatform && constraints.maxWidth >= _railBreakpoint;
          if (wide) {
            final expanded = constraints.maxWidth >= _expandedBreakpoint;
            if (_sidebarExpanded != expanded) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _sidebarExpanded = expanded);
              });
            }
            return _desktopShell(p);
          }
          return _compactShell(p);
        },
      ),
    );
  }

  // ── Compact shell (mobile) ────────────────────────────────────────────
  Widget _compactShell(_Palette p) {
    final learn =
    _currentRoute == '/learn' ? context.watch<LearningProvider>() : null;
    final learnTitle = learn?.currentCourseTitle;
    final hasLearnCourse = learnTitle != null && learnTitle.isNotEmpty;
    final onProfile = _currentRoute == '/profile';
    // Only subscribes while actually on the profile tab -- elsewhere this
    // never rebuilds the shell over profile-only scroll state.
    final profileScrolledPast =
    onProfile ? context.watch<ProfileProvider>().scrolledPastCover : true;
    // "Profile" as a label is redundant here — the cover photo already says
    // where you are. Once you've scrolled past it (the same point the big
    // name in the body has scrolled out of view), the bar takes over
    // showing that name instead, the way iOS's collapsing title works.
    final profileTitle = profileScrolledPast
        ? (context.watch<AuthProvider>().user?.username ?? '')
        : '';
    return Scaffold(
      extendBody: true, // content scrolls behind the glass bar
      extendBodyBehindAppBar: onProfile,
      backgroundColor: p.paper,
      appBar: _DashAppBar(
        palette: p,
        title: onProfile
            ? profileTitle
            : (hasLearnCourse ? learnTitle : _routeTitle),
        compact: true,
        showDateChip: false,
        titleFlag: hasLearnCourse ? learn!.currentCourseFlag : null,
        onFlagTap: hasLearnCourse ? _showSavedLearningLanguages : null,
        onTitleTap: hasLearnCourse
            ? () => Navigator.of(context)
            .pushNamed('/learn', arguments: {'browse': true})
            : null,
        transparent: onProfile && !profileScrolledPast,
      ),
      drawer: _MobileDrawer(
        palette: p,
        onNavigate: _selectRoute,
        currentRoute: _currentRoute,
      ),
      body: Column(
        children: [
          const DeleteAccountBanner(),
          Expanded(
            child: Stack(
              children: [
                _bodyForRoute(_currentRoute),
                const PushPrompt(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _MobileNav(
        palette: p,
        currentRoute: _currentRoute,
        onSelect: (route) => _selectRoute(route),
      ),
    );
  }

  Future<void> _showSavedLearningLanguages() async {
    final lp = context.read<LearningProvider>();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final c = DbColors.of(context);
    final itemStyle = DbType.body.copyWith(fontSize: 14, color: c.text);
    const flags = {'Arabic':'🇮🇶','Chinese':'🇨🇳','English':'🇬🇧','Spanish':'🇪🇸','French':'🇫🇷','German':'🇩🇪','Japanese':'🇯🇵','Korean':'🇰🇷','Turkish':'🇹🇷'};
    const names = {'Arabic':'العربية','Chinese':'الصينية','English':'الإنجليزية','Spanish':'الإسبانية','French':'الفرنسية','German':'الألمانية','Japanese':'اليابانية','Korean':'الكورية','Turkish':'التركية'};

    List<Map<String, dynamic>> entries = [];
    try {
      final response = await lp.api.get('/enrollment/enrolled');
      entries = (response.data['enrolled'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (error) {
      debugPrint('Saved courses unavailable: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
          Text('Could not load saved courses. Check your connection.')));
      return;
    }
    if (!mounted) return;
    final languages = entries
        .map((row) => row['language']?.toString() ?? '')
        .where((lang) => lang.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    String? expanded = lp.learningLang;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, update) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.65),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), children: [
              Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Text(ar ? 'اللغات المحفوظة' : 'Your saved languages',
                  style: DbType.label.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: c.textMuted))),
              for (final language in languages) ...[
                ListTile(
                  dense: true,
                  minTileHeight: 48,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: Text(flags[language] ?? '🌐', style: const TextStyle(fontSize: 22)),
                  title: Text(ar ? names[language] ?? language : language,
                    style: itemStyle.copyWith(fontWeight: FontWeight.w600)),
                  trailing: Icon(expanded == language
                      ? LucideIcons.chevronUp
                      : LucideIcons.chevronDown),
                  onTap: () => update(
                          () => expanded = expanded == language ? null : language),
                ),
                if (expanded == language)
                  for (final course
                  in entries.where((row) => row['language'] == language))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 18),
                      child: ListTile(
                        dense: true,
                        minTileHeight: 48,
                        contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 0),
                        selected: course['course_id']?.toString() == lp.learningCourseId,
                        selectedTileColor: c.success.withValues(alpha: 0.08),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        titleTextStyle: itemStyle,
                        subtitleTextStyle: itemStyle.copyWith(fontSize: 11, color: c.textMuted),
                        title: Text(course['name']?.toString() ??
                            course['course_id'].toString()),
                        subtitle: Text(ar && course['level'] == 'Beginner' ? 'مبتدئ' : course['level']?.toString() ?? ''),
                        trailing:
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          if (course['course_id']?.toString() ==
                              lp.learningCourseId)
                            Icon(LucideIcons.check, size: 17, color: c.success),
                          IconButton(
                            tooltip: ar ? 'إزالة من المحفوظات' : 'Remove from saved courses',
                            icon: Icon(LucideIcons.trash2, size: 17, color: c.textMuted),
                            onPressed: () async {
                              final id = course['course_id']?.toString();
                              if (id == null) return;
                              final confirmed = await showDialog<bool>(
                                context: sheetContext,
                                builder: (dialogContext) => AlertDialog(
                                  title: Text(ar ? 'إزالة الدورة المحفوظة؟' : 'Remove saved course?'),
                                  content: Text(ar ? 'إزالة هذه الدورة من المحفوظات؟ سيبقى تقدمك والدروس المكتملة محفوظة.' : 'Remove this course from your saved list? Your completed lessons and progress will not be erased.'),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: Text(ar ? 'إلغاء' : 'Cancel')),
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: Text(ar ? 'إزالة' : 'Remove')),
                                  ],
                                ),
                              );
                              if (confirmed != true) return;
                              try {
                                await lp.api.delete(
                                    '/enrollment/enroll/${Uri.encodeComponent(id)}');
                                final prefs =
                                await SharedPreferences.getInstance();
                                if (prefs.getString(
                                    'learning_course_for_$language') ==
                                    id) {
                                  await prefs
                                      .remove('learning_course_for_$language');
                                }
                                if (id == lp.learningCourseId) {
                                  await lp.hydratePersistedChoice();
                                }
                                entries.removeWhere(
                                        (row) => row['course_id'] == id);
                                update(() {
                                  languages
                                    ..clear()
                                    ..addAll(entries
                                        .map((row) =>
                                    row['language']?.toString() ?? '')
                                        .where((value) => value.isNotEmpty)
                                        .toSet());
                                  languages.sort();
                                });
                              } catch (error) {
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(const SnackBar(
                                      content: Text(
                                          'Could not remove the course. Try again.')));
                                }
                              }
                            },
                          ),
                        ]),
                        onTap: () async {
                          final id = course['course_id']?.toString();
                          if (id == null) return;
                          try {
                            await lp.api.post('/enrollment/activate',
                                data: {'courseId': id});
                            await lp.setLearningLang(language);
                            await lp.setLearningCourseId(id);
                            if (!sheetContext.mounted) return;
                            Navigator.pop(sheetContext);
                            if (!mounted) return;
                            _selectRoute('/learn');
                          } catch (error) {
                            if (sheetContext.mounted) {
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                      content:
                                      Text('Could not open this course.')));
                            }
                          }
                        },
                      ),
                    ),
              ],
              const SizedBox(height: 8),
              Divider(height: 1, color: c.border),
              ListTile(
                dense: true,
                minTileHeight: 48,
                leading: Icon(LucideIcons.plus, size: 20, color: c.success),
                title: Text(ar ? 'إضافة دورة' : 'Add a course',
                  style: itemStyle.copyWith(fontWeight: FontWeight.w700, color: c.success)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.pushNamed(context, '/courses-picker');
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ── Desktop shell ─────────────────────────────────────────────────────
  Widget _desktopShell(_Palette p) {
    final learn =
    _currentRoute == '/learn' ? context.watch<LearningProvider>() : null;
    final learnTitle = learn?.currentCourseTitle;
    final hasLearnCourse = learnTitle != null && learnTitle.isNotEmpty;
    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Sidebar(
              palette: p,
              expanded: _sidebarExpanded,
              currentRoute: _currentRoute,
              onNavigate: _selectRoute,
              onToggle: () =>
                  setState(() => _sidebarExpanded = !_sidebarExpanded),
            ),
            Container(width: 1, color: p.line),
            Expanded(
              child: Column(
                children: [
                  _DashAppBar(
                    palette: p,
                    title: hasLearnCourse ? learnTitle : _routeTitle,
                    compact: false,
                    showDateChip: false,
                    titleFlag: hasLearnCourse ? learn!.currentCourseFlag : null,
                    onFlagTap:
                    hasLearnCourse ? _showSavedLearningLanguages : null,
                    onTitleTap: hasLearnCourse
                        ? () => Navigator.of(context)
                        .pushNamed('/learn', arguments: {'browse': true})
                        : null,
                  ),
                  const DeleteAccountBanner(),
                  Expanded(
                    child: Stack(
                      children: [
                        _bodyForRoute(_currentRoute),
                        const PushPrompt(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _DashAppBar — mirrors React AppBar.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _DashAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _DashAppBar({
    required this.palette,
    required this.title,
    required this.compact,
    this.showDateChip = false,
    this.titleFlag,
    this.onFlagTap,
    this.onTitleTap,
    this.transparent = false,
  });

  final _Palette palette;
  final String title;
  final bool compact;
  final bool showDateChip;

  /// True while a screen behind this bar wants it floating over a photo
  /// (currently: the profile tab, before scrolling past its cover) —
  /// no background/border, and every icon/label switches to white so it
  /// stays legible over an arbitrary photo instead of the normal palette.
  final bool transparent;

  /// Language flag shown before the title — e.g. the open course's flag
  /// on the '/learn' tab. Null shows a plain title, no flag.
  final String? titleFlag;
  final VoidCallback? onFlagTap;

  /// Makes the flag + title tappable (jumps to "browse all courses") when
  /// set, instead of a separate globe icon — keeps the bar uncluttered.
  /// Null leaves the title non-interactive.
  final VoidCallback? onTitleTap;

  static const double _baseHeight = 64;
  static const double _baseHeightCompact = 56;

  @override
  Size get preferredSize {
    // PreferredSizeWidget can't read context, so we rely on the MediaQuery
    // captured at build time via `_safeTop`. Scaffold asks for the size
    // once; the build then pads by the same amount.
    return const Size.fromHeight(_baseHeight);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final baseHeight = compact ? _baseHeightCompact : _baseHeight;
    final iconColor = transparent ? Colors.white : palette.slate;
    final textColor = transparent ? Colors.white : palette.ink;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      // Total height = safe-area inset + base. The Container paints
      // its background under the status bar; content sits below.
      // No explicit height: Padding(top: topInset) + SizedBox(baseHeight)
      // naturally produces topInset + baseHeight. No 1px rounding.
      decoration: BoxDecoration(
        color: transparent ? Colors.transparent : palette.surface,
        border: transparent
            ? null
            : Border(bottom: BorderSide(color: palette.line, width: 1)),
      ),
      padding: EdgeInsets.only(top: topInset),
      child: SizedBox(
        height: baseHeight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 28),
          child: Row(
            children: [
              if (compact) ...[
                Builder(
                  builder: (ctx) => Transform.translate(
                    offset: const Offset(-4, 0),
                    child: IconButton(
                      icon: const Icon(LucideIcons.menu, size: 22),
                      color: iconColor,
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                ),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: _TappableTitle(
                        onTap: onTitleTap,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (titleFlag != null && titleFlag!.isNotEmpty) ...[
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onFlagTap,
                                child: Padding(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(titleFlag!,
                                      style: const TextStyle(
                                          fontSize: 20, height: 1.0)),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: compact ? 18 : 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showDateChip) ...[
                      const SizedBox(width: 10),
                      _DateChip(palette: palette),
                    ],
                  ],
                ),
              ),
              if (compact)
                IconButton(
                  icon: const Icon(LucideIcons.search, size: 20),
                  color: iconColor,
                  onPressed: () => Navigator.pushNamed(context, '/search'),
                ),
              NotificationBell(color: transparent ? Colors.white : null),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps the app-bar title in an InkWell when [onTap] is set, so the flag +
/// title itself is the "browse all courses" action — no separate icon
/// needed. Plain, non-interactive title when [onTap] is null.
class _TappableTitle extends StatelessWidget {
  const _TappableTitle({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: child,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Telegram-style (iOS 26 "Liquid Glass") bottom tab bar — v2
// with truly animated icons: the icon's own PARTS move (like Telegram's
// Lottie tab icons), not the whole icon being rotated/scaled.
//
// HOW TO APPLY (dashboard_screen.dart):
//   1. Add at the top:   import 'dart:math' as math;
//                        import 'package:flutter/physics.dart';
//   2. Delete the old `_MobileNav`, `_ChatTabIcon` (and `_AliveIcon` /
//      `_GlassRimPainter` if you pasted v1) and paste everything below.
//   3. In `_compactShell`, keep `extendBody: true,` on the Scaffold.
//
// Icons (each drawn part-by-part, outline when idle → filled when selected):
//   Home     calendar: rings jump one after another, body squashes,
//            a check mark draws itself inside
//   Learning book: two pages turn over, one after the other
//   School   cap: hops and tilts, the tassel swings like a pendulum
//   Chat     bubble: pops, three typing dots bounce in sequence
//   You      person: shoulders shrug, head hops and nods
//
// Interaction:
//   • Touch down → the icon under your finger squishes (anticipation)
//   • Release → its animation plays and the lens springs to it
//   • Drag along the bar → each icon comes alive as the lens passes over it,
//     with a haptic tick; outline→filled morphs smoothly with the lens
// ═══════════════════════════════════════════════════════════════════════════

class _MobileNav extends StatefulWidget {
  const _MobileNav({
    required this.palette,
    required this.currentRoute,
    required this.onSelect,
  });
  final _Palette palette;
  final String currentRoute;
  final ValueChanged<String> onSelect;

  @override
  State<_MobileNav> createState() => _MobileNavState();
}

class _MobileNavState extends State<_MobileNav> with TickerProviderStateMixin {
  static const double _barHeight = 62;
  static const double _lensInset = 4;

  /// Must stay in the same order as `_mobileTabs(context)`.
  static const _routes = [
    '/dashboard',
    '/learn',
    '/school',
    '/chat',
    '/profile'
  ];
  static const _glyphs = [
    _Glyph.calendar,
    _Glyph.book,
    _Glyph.cap,
    _Glyph.chat,
    _Glyph.person,
  ];
  static const _homeRoutes = [
    '/dashboard',
    '/body',
    '/ledger',
    '/work',
    '/widgets',
  ];

  static const _spring =
  SpringDescription(mass: 1, stiffness: 380, damping: 27);

  late final AnimationController _pos =
  AnimationController.unbounded(vsync: this);

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    reverseDuration: const Duration(milliseconds: 260),
  );

  /// One timeline per icon. 1.0 = resting pose, play with forward(from: 0).
  late final List<AnimationController> _iconCtrls = List.generate(
    _routes.length,
        (_) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
      value: 1,
    ),
  );

  bool _dragging = false;
  int _hover = 0;

  int? _indexFor(String route) {
    if (_homeRoutes.contains(route)) return 0;
    final i = _routes.indexOf(route);
    return i < 0 ? null : i;
  }

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void initState() {
    super.initState();
    final i = _indexFor(widget.currentRoute) ?? 0;
    _pos.value = i.toDouble();
    _hover = i;
  }

  @override
  void didUpdateWidget(covariant _MobileNav old) {
    super.didUpdateWidget(old);
    final prev = _indexFor(old.currentRoute);
    final next = _indexFor(widget.currentRoute);
    if (next != null && next != prev && !_dragging) {
      _springTo(next.toDouble());
      _hover = next;
      if (!_iconCtrls[next].isAnimating) _playIcon(next);
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    _press.dispose();
    for (final c in _iconCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _springTo(double target, {double velocity = 0}) {
    if (_reduceMotion) {
      _pos.value = target;
      return;
    }
    _pos.animateWith(SpringSimulation(_spring, _pos.value, target, velocity));
  }

  void _playIcon(int i) {
    if (_reduceMotion) return;
    _iconCtrls[i].forward(from: 0);
  }

  void _activate(int i, {double velocity = 0}) {
    HapticFeedback.selectionClick();
    _springTo(i.toDouble(), velocity: velocity);
    _playIcon(i);
    setState(() => _hover = i);
    if (_indexFor(widget.currentRoute) != i) widget.onSelect(_routes[i]);
  }

  double _logicalDx(double dx, double width, bool rtl) => rtl ? width - dx : dx;

  int _indexAt(double dx, double width, bool rtl) {
    final tabW = width / _routes.length;
    return (_logicalDx(dx, width, rtl) / tabW)
        .floor()
        .clamp(0, _routes.length - 1);
  }

  void _dragTo(double dx, double width, bool rtl) {
    final tabW = width / _routes.length;
    final pos = (_logicalDx(dx, width, rtl) / tabW - 0.5)
        .clamp(0.0, (_routes.length - 1).toDouble());
    _pos.value = pos;
    final h = pos.round();
    if (h != _hover) {
      HapticFeedback.selectionClick();
      _playIcon(h); // icon comes alive as the lens passes over it
      setState(() => _hover = h);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final tabs = _mobileTabs(context);
    final active = _indexFor(widget.currentRoute);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: SizedBox(
        height: _barHeight,
        child: LayoutBuilder(
          builder: (context, c) {
            final width = c.maxWidth;
            final tabW = width / tabs.length;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                _press.forward();
                setState(
                        () => _hover = _indexAt(d.localPosition.dx, width, rtl));
              },
              onTapUp: (d) {
                _press.reverse();
                _activate(_indexAt(d.localPosition.dx, width, rtl));
              },
              onTapCancel: () => _press.reverse(),
              onHorizontalDragStart: (d) {
                _dragging = true;
                _pos.stop();
                _press.forward();
                _dragTo(d.localPosition.dx, width, rtl);
              },
              onHorizontalDragUpdate: (d) =>
                  _dragTo(d.localPosition.dx, width, rtl),
              onHorizontalDragEnd: (d) {
                _dragging = false;
                _press.reverse();
                final v = d.velocity.pixelsPerSecond.dx / tabW;
                final target = _pos.value.round();
                HapticFeedback.selectionClick();
                _springTo(target.toDouble(), velocity: rtl ? -v : v);
                setState(() => _hover = target);
                if (active != target) widget.onSelect(_routes[target]);
              },
              onHorizontalDragCancel: () {
                _dragging = false;
                _press.reverse();
                if (active != null) _springTo(active.toDouble());
              },
              child: AnimatedBuilder(
                animation: Listenable.merge([_pos, _press, ..._iconCtrls]),
                builder: (context, _) {
                  final pos = _pos.value;
                  final press = Curves.easeOut.transform(_press.value);

                  final vel = _dragging ? 0.0 : _pos.velocity.abs();
                  final stretch = (vel * 0.055).clamp(0.0, 0.38);

                  final baseW = tabW - _lensInset * 2;
                  final baseH = _barHeight - _lensInset * 2;
                  final lensW = baseW * (1 + stretch + 0.10 * press);
                  final lensH = baseH * (1 - stretch * 0.22 + 0.14 * press);
                  final logicalCx = (pos + 0.5) * tabW;
                  final cx = rtl ? width - logicalCx : logicalCx;
                  final showLens = active != null || _dragging;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Floating shadow
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius:
                              BorderRadius.circular(_barHeight / 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                      alpha: p.isDark ? 0.40 : 0.10),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Frosted glass
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(_barHeight / 2),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    p.surface.withValues(
                                        alpha: p.isDark ? 0.58 : 0.66),
                                    p.surface.withValues(
                                        alpha: p.isDark ? 0.70 : 0.80),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Glass rim light
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _GlassRimPainter(
                                isDark: p.isDark, line: p.line),
                          ),
                        ),
                      ),

                      // Lens
                      Positioned(
                        left: cx - lensW / 2,
                        top: (_barHeight - lensH) / 2,
                        width: lensW,
                        height: lensH,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: showLens ? 1 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(lensH / 2),
                                color: Color.lerp(
                                  p.ink.withValues(
                                      alpha: p.isDark ? 0.11 : 0.065),
                                  Colors.white.withValues(
                                      alpha: p.isDark ? 0.16 : 0.60),
                                  press,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                      alpha: (p.isDark ? 0.06 : 0.0) +
                                          0.35 * press),
                                  width: 0.8,
                                ),
                                boxShadow: press > 0
                                    ? [
                                  BoxShadow(
                                    color: Colors.black
                                        .withValues(alpha: 0.10 * press),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Tabs
                      Positioned.fill(
                        child: Row(
                          children: List.generate(tabs.length, (i) {
                            final tab = tabs[i];
                            final cover = showLens
                                ? (1 - (pos - i).abs()).clamp(0.0, 1.0)
                                : 0.0;
                            final color =
                            Color.lerp(p.slate, p.primary, cover)!;

                            Widget icon = _TabGlyph(
                              glyph: _glyphs[i],
                              t: _iconCtrls[i].value,
                              fill: Curves.easeInOut.transform(cover),
                              press: i == _hover ? press : 0,
                              color: color,
                              cutout: p.surface,
                            );
                            if (tab.route == '/chat') {
                              icon = _ChatTabIcon(child: icon);
                            }

                            return Expanded(
                              child: Semantics(
                                selected: i == active,
                                button: true,
                                label: tab.label,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    icon,
                                    const SizedBox(height: 2),
                                    Text(
                                      tab.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        height: 1.1,
                                        letterSpacing: 0.1,
                                        fontWeight: cover > 0.5
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Animated vector tab icons
// ═══════════════════════════════════════════════════════════════════════════

enum _Glyph { calendar, book, cap, chat, person }

class _TabGlyph extends StatelessWidget {
  const _TabGlyph({
    required this.glyph,
    required this.t,
    required this.fill,
    required this.press,
    required this.color,
    required this.cutout,
  });

  final _Glyph glyph;

  /// Animation timeline, 0 → 1 (1 = resting pose).
  final double t;

  /// 0 = outline (idle), 1 = filled (selected).
  final double fill;

  /// 0 → 1 while the finger is down on this tab.
  final double press;

  final Color color;

  /// Colour used for details cut into a filled icon (the bar surface).
  final Color cutout;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 27,
      height: 27,
      child: CustomPaint(
        painter: _TabGlyphPainter(
          glyph: glyph,
          t: t,
          fill: fill,
          press: press,
          color: color,
          cutout: cutout,
        ),
      ),
    );
  }
}

class _TabGlyphPainter extends CustomPainter {
  _TabGlyphPainter({
    required this.glyph,
    required this.t,
    required this.fill,
    required this.press,
    required this.color,
    required this.cutout,
  });

  final _Glyph glyph;
  final double t;
  final double fill;
  final double press;
  final Color color;
  final Color cutout;

  // ── helpers ─────────────────────────────────────────────────────────
  static const double _w = 1.8;

  /// Progress of a sub-segment [a, b] of the timeline, clamped to 0..1.
  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// Decaying wobble that starts and ends at 0.
  static double _damp(double t, [double cycles = 2.5]) =>
      math.sin(t * cycles * math.pi) * (1 - t);

  /// Up-and-back arc 0 → 1 → 0.
  static double _arc(double t) => math.sin(math.pi * t);

  Paint _stroke(Color c, [double w = _w]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;

  Paint _fill(Color c) => Paint()
    ..style = PaintingStyle.fill
    ..color = c;

  Color get _body => color.withValues(alpha: color.a * fill);
  Color get _detail => Color.lerp(color, cutout, fill)!;

  static Path _partial(Path p, double f) {
    final out = Path();
    for (final m in p.computeMetrics()) {
      out.addPath(m.extractPath(0, m.length * f), Offset.zero);
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    // Anticipation squish while the finger is down.
    canvas.translate(12, 21);
    canvas.scale(1 + 0.06 * press, 1 - 0.12 * press);
    canvas.translate(-12, -21);

    switch (glyph) {
      case _Glyph.calendar:
        _calendar(canvas);
        break;
      case _Glyph.book:
        _book(canvas);
        break;
      case _Glyph.cap:
        _cap(canvas);
        break;
      case _Glyph.chat:
        _chat(canvas);
        break;
      case _Glyph.person:
        _person(canvas);
        break;
    }
  }

  // ── Home: calendar ──────────────────────────────────────────────────
  void _calendar(Canvas c) {
    final squash = _damp(_seg(t, 0.0, 0.8), 2);
    c.save();
    c.translate(12, 21);
    c.scale(1 + 0.05 * squash, 1 - 0.08 * squash);
    c.translate(-12, -21);

    final body = Path()
      ..addRRect(RRect.fromLTRBR(3, 5, 21, 21, const Radius.circular(3.5)));
    c.drawPath(body, _fill(_body));
    c.drawPath(body, _stroke(color));
    c.drawLine(const Offset(3.9, 10), const Offset(20.1, 10), _stroke(_detail));

    // Binder rings jump one after the other.
    final r1 = -2.0 * _arc(_seg(t, 0.0, 0.35));
    final r2 = -2.0 * _arc(_seg(t, 0.12, 0.47));
    c.drawLine(Offset(8, 3 + r1), Offset(8, 7 + r1), _stroke(color));
    c.drawLine(Offset(16, 3 + r2), Offset(16, 7 + r2), _stroke(color));

    // Check mark draws itself (selected state).
    final prog = Curves.easeOutCubic.transform(_seg(t, 0.3, 0.8));
    if (fill > 0.01 && prog > 0) {
      final check = Path()
        ..moveTo(8.6, 15.4)
        ..lineTo(11, 17.8)
        ..lineTo(15.6, 13.2);
      c.drawPath(
        _partial(check, prog),
        _stroke(_detail.withValues(alpha: fill), 2),
      );
    }
    c.restore();
  }

  // ── Learning: book with turning pages ───────────────────────────────
  void _book(Canvas c) {
    final squash = _damp(_seg(t, 0.0, 0.9), 2);
    c.save();
    c.translate(12, 20.5);
    c.scale(1 + 0.04 * squash, 1 - 0.06 * squash);
    c.translate(-12, -20.5);

    final left = Path()
      ..moveTo(12, 7)
      ..cubicTo(9.5, 5.3, 6.5, 5, 3, 5.5)
      ..lineTo(3, 19)
      ..cubicTo(6.5, 18.5, 9.5, 18.8, 12, 20.5)
      ..close();
    final right = Path()
      ..moveTo(12, 7)
      ..cubicTo(14.5, 5.3, 17.5, 5, 21, 5.5)
      ..lineTo(21, 19)
      ..cubicTo(17.5, 18.5, 14.5, 18.8, 12, 20.5)
      ..close();
    for (final page in [left, right]) {
      c.drawPath(page, _fill(_body));
      c.drawPath(page, _stroke(color));
    }
    c.drawLine(const Offset(12, 7), const Offset(12, 20.5), _stroke(_detail));

    // Two pages turn over, staggered.
    final pageFill = Color.lerp(cutout, color, fill)!;
    final pageEdge = Color.lerp(color, cutout, fill)!;
    for (final window in const [
      [0.05, 0.62],
      [0.25, 0.85],
    ]) {
      final p = Curves.easeInOutCubic.transform(_seg(t, window[0], window[1]));
      if (p <= 0 || p >= 1) continue;
      final cosA = math.cos(math.pi * p);
      final lift = 1.8 * math.sin(math.pi * p);
      final x = 12 + 9 * cosA;
      final sheet = Path()
        ..moveTo(12, 7)
        ..quadraticBezierTo(12 + 4.5 * cosA, 4.9 - lift, x, 5.5 - lift)
        ..lineTo(x, 19 - lift * 0.4)
        ..quadraticBezierTo(12 + 4.5 * cosA, 18.4 - lift * 0.2, 12, 20.5)
        ..close();
      c.drawPath(sheet, _fill(pageFill));
      c.drawPath(sheet, _stroke(pageEdge, 1.5));
    }
    c.restore();
  }

  // ── School: graduation cap with swinging tassel ─────────────────────
  void _cap(Canvas c) {
    final hop = _arc(_seg(t, 0.0, 0.45));
    c.save();
    c.translate(12, 12);
    c.translate(0, -3 * hop);
    c.rotate(-0.14 * hop);
    c.translate(-12, -12);

    final base = Path()
      ..moveTo(6, 10.8)
      ..lineTo(6, 15.3)
      ..cubicTo(6, 17.3, 8.7, 19, 12, 19)
      ..cubicTo(15.3, 19, 18, 17.3, 18, 15.3)
      ..lineTo(18, 10.8);
    c.drawPath(Path.from(base)..close(), _fill(_body));
    c.drawPath(base, _stroke(color));

    final board = Path()
      ..moveTo(12, 4)
      ..lineTo(22, 9)
      ..lineTo(12, 14)
      ..lineTo(2, 9)
      ..close();
    c.drawPath(board, _fill(Color.lerp(cutout, color, fill)!));
    c.drawPath(board, _stroke(color));

    if (fill > 0.01) {
      final seam = Path()
        ..moveTo(6.6, 12.2)
        ..lineTo(12, 15.1)
        ..lineTo(17.4, 12.2);
      c.drawPath(seam, _stroke(cutout.withValues(alpha: fill), 1.2));
    }

    // Tassel: pendulum swing from the board edge.
    final s = _seg(t, 0.15, 1.0);
    final swing = 0.75 * math.sin(s * 3 * math.pi) * (1 - s);
    c.save();
    c.translate(20, 10);
    c.rotate(swing);
    c.drawLine(Offset.zero, const Offset(0, 5.2), _stroke(color, 1.6));
    c.drawCircle(const Offset(0, 6.2), 1.2, _fill(color));
    c.restore();

    c.restore();
  }

  // ── Chat: bubble pops, typing dots bounce ───────────────────────────
  void _chat(Canvas c) {
    final pop = _damp(_seg(t, 0.0, 0.7), 2);
    c.save();
    c.translate(6, 20);
    c.scale(1 + 0.10 * pop, 1 + 0.10 * pop);
    c.rotate(-0.05 * pop);
    c.translate(-6, -20);

    final bubble = Path()
      ..moveTo(12, 3.5)
      ..cubicTo(6.8, 3.5, 3, 7, 3, 11.3)
      ..cubicTo(3, 13.6, 4.1, 15.6, 5.9, 17)
      ..lineTo(5, 20.5)
      ..lineTo(9.3, 18.6)
      ..cubicTo(10.2, 18.9, 11.1, 19, 12, 19)
      ..cubicTo(17.2, 19, 21, 15.6, 21, 11.3)
      ..cubicTo(21, 7, 17.2, 3.5, 12, 3.5)
      ..close();
    c.drawPath(bubble, _fill(_body));
    c.drawPath(bubble, _stroke(color));

    if (t < 1) {
      final env = (_arc(t) * 2.2).clamp(0.0, 1.0);
      for (var i = 0; i < 3; i++) {
        final a = 0.10 + 0.12 * i;
        final dy = -1.8 * _arc(_seg(t, a, a + 0.28)) -
            1.2 * _arc(_seg(t, a + 0.36, a + 0.6));
        c.drawCircle(
          Offset(8 + 4.0 * i, 11.3 + dy),
          1.3,
          _fill(_detail.withValues(alpha: env)),
        );
      }
    }
    c.restore();
  }

  // ── You: person hops, nods, shrugs ──────────────────────────────────
  void _person(Canvas c) {
    final ring = Path()
      ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9.5));
    c.drawPath(ring, _fill(_body));

    final hop = _arc(_seg(t, 0.0, 0.4));
    final nod = _damp(_seg(t, 0.3, 1.0), 2);
    final shrug = _arc(_seg(t, 0.08, 0.5));
    final silhouette = cutout.withValues(alpha: fill);

    c.save();
    c.clipPath(ring);

    // Shoulders
    c.save();
    c.translate(0, -1.2 * shrug);
    final shoulders = Path()
      ..moveTo(6.3, 18.6)
      ..cubicTo(7.5, 16.4, 9.6, 15.2, 12, 15.2)
      ..cubicTo(14.4, 15.2, 16.5, 16.4, 17.7, 18.6);
    c.drawPath(
      Path.from(shoulders)
        ..lineTo(17.7, 24)
        ..lineTo(6.3, 24)
        ..close(),
      _fill(silhouette),
    );
    c.drawPath(shoulders, _stroke(_detail));
    c.restore();

    // Head
    final head = Offset(12 + 1.0 * nod, 9.8 - 2.2 * hop + 0.5 * nod.abs());
    c.drawCircle(head, 3.1, _fill(silhouette));
    c.drawCircle(head, 3.1, _stroke(_detail));

    c.restore();
    c.drawPath(ring, _stroke(color));
  }

  @override
  bool shouldRepaint(covariant _TabGlyphPainter o) =>
      o.t != t ||
          o.fill != fill ||
          o.press != press ||
          o.color != color ||
          o.cutout != cutout ||
          o.glyph != glyph;
}

// ═══════════════════════════════════════════════════════════════════════════
// Chat unread badge — pops in/out elastically
// ═══════════════════════════════════════════════════════════════════════════

class _ChatTabIcon extends StatelessWidget {
  const _ChatTabIcon({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final count = context.select<ChatProvider, int>((c) => c.unreadCount);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: -9,
          top: -4,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.elasticOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: count > 0
                ? Container(
              key: ValueKey(count > 99 ? 100 : count),
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              constraints: const BoxConstraints(minWidth: 18),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B30),
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
                : const SizedBox.shrink(key: ValueKey(0)),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Glass rim
// ═══════════════════════════════════════════════════════════════════════════

class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter({required this.isDark, required this.line});
  final bool isDark;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(size.height / 2),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.22 : 0.95),
          Colors.white.withValues(alpha: isDark ? 0.05 : 0.30),
          line.withValues(alpha: 0.65),
        ],
        stops: const [0, 0.5, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter old) =>
      old.isDark != isDark || old.line != line;
}
// ═══════════════════════════════════════════════════════════════════════════
// _Sidebar — mirrors React Sidebar.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _Sidebar extends StatefulWidget {
  const _Sidebar({
    required this.palette,
    required this.expanded,
    required this.currentRoute,
    required this.onNavigate,
    required this.onToggle,
  });

  final _Palette palette;
  final bool expanded;
  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback onToggle;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  static const _prefsKey = 'daybook:nav-groups';
  Set<String> _open = {'languages', 'school'};

  @override
  void initState() {
    super.initState();
    _loadOpen();
  }

  Future<void> _loadOpen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && mounted) {
        final list = (jsonDecode(raw) as List).cast<String>();
        setState(() => _open = list.toSet());
      }
    } catch (_) {}
  }

  Future<void> _saveOpen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_open.toList()));
    } catch (_) {}
  }

  void _toggle(String id) {
    setState(() {
      if (_open.contains(id)) {
        _open.remove(id);
      } else {
        _open.add(id);
      }
    });
    _saveOpen();
  }

  bool _isActive(String route) =>
      _activeMenuRoute(context, widget.currentRoute) == route;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final expanded = widget.expanded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: expanded ? 232 : 72,
      color: p.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ──
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line, width: 1)),
            ),
            child: expanded
                ? Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 4),
                    child: Row(
                      children: [
                        _BrandMark(palette: p),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Erydu',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.3,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _IconGhostButton(
                  icon: LucideIcons.chevronsLeft,
                  palette: p,
                  onTap: widget.onToggle,
                  tooltip: context.t('auto.collapse'),
                ),
              ],
            )
                : Center(
              child: _IconGhostButton(
                icon: LucideIcons.menu,
                palette: p,
                onTap: widget.onToggle,
                tooltip: context.t('auto.expand'),
              ),
            ),
          ),

          // ── Body ──
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              children: [
                // Top — Home
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: _SidebarItem(
                    label: _tr(context, 'nav.coherent.home', 'Home'),
                    icon: LucideIcons.calendar,
                    activeIcon: LucideIcons.calendarCheck,
                    expanded: expanded,
                    isActive: _isActive('/dashboard'),
                    palette: p,
                    onTap: () => widget.onNavigate('/dashboard'),
                  ),
                ),

                // Search button (expanded only)
                if (expanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                    child: Material(
                      color: p.paper,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => Navigator.pushNamed(context, '/search'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: p.line),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(LucideIcons.search,
                                  size: 15, color: p.slate),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.t('nav.search'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.slate,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: p.line),
                                ),
                                child: Text(
                                  '⌘K',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.slate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Divider
                Padding(
                  padding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: Container(height: 1, color: p.line),
                ),

                // ── 6 collapsible groups ──
                for (final g in _navGroups(context)) ...[
                  _SidebarGroupHeader(
                    group: g,
                    expanded: expanded,
                    open: _open.contains(g.id),
                    palette: p,
                    onToggle: () => _toggle(g.id),
                  ),
                  if (_open.contains(g.id) && expanded)
                    ...g.items.map((item) {
                      final swapInShell = _shellSections.contains(item.route);
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(start: 14),
                        child: _SidebarItem(
                          label: item.label,
                          icon: item.icon,
                          activeIcon: item.activeIcon,
                          expanded: expanded,
                          isActive: _isActive(item.route),
                          palette: p,
                          onTap: () {
                            if (swapInShell) {
                              widget.onNavigate(item.route);
                            } else {
                              Navigator.pushNamed(context, item.route);
                            }
                          },
                        ),
                      );
                    }),
                ],

                // ── Standalone links ──
                for (final link in _standaloneLinks(context))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: _SidebarItem(
                      label: link.label,
                      icon: link.icon,
                      activeIcon: link.activeIcon,
                      expanded: expanded,
                      isActive: _isActive(link.route),
                      palette: p,
                      onTap: () {
                        if (link.route == '/support') {
                          showSupportSheet(context);
                        } else if (_shellSections.contains(link.route)) {
                          widget.onNavigate(link.route);
                        } else {
                          Navigator.pushNamed(context, link.route);
                        }
                      },
                    ),
                  ),

                const SizedBox(height: 10),
                _SidebarItem(
                  label: Localizations.localeOf(context).languageCode == 'ar'
                      ? 'تسجيل الخروج'
                      : 'Log out',
                  icon: LucideIcons.logOut,
                  activeIcon: LucideIcons.logOut,
                  expanded: expanded,
                  isActive: false,
                  palette: p,
                  onTap: () => _confirmSidebarLogout(context),
                ),
                const SizedBox(height: 12),

                // ── Legal ──
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                  child: Text(
                    context.t('nav.legal'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: p.slate,
                    ),
                  ),
                ),
                for (final link in _legalLinks(context))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: _SidebarItem(
                      label: link.label,
                      icon: link.icon,
                      activeIcon: link.activeIcon,
                      expanded: expanded,
                      isActive: false,
                      palette: p,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LegalScreen(
                            slug: link.route.replaceFirst('/legal/', ''),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          _ThemeToggle(palette: p, expanded: expanded),
        ],
      ),
    );
  }
}

// ── Sidebar group header (collapsible) ─────────────────────────────
class _SidebarGroupHeader extends StatelessWidget {
  const _SidebarGroupHeader({
    required this.group,
    required this.expanded,
    required this.open,
    required this.palette,
    required this.onToggle,
  });
  final _NavGroup group;
  final bool expanded;
  final bool open;
  final _Palette palette;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tile = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onToggle,
        child: Container(
          height: 38,
          padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
          child: expanded
              ? Row(
            children: [
              group.id == 'library'
                  ? _MenuGlyph(
                kind: 'library',
                fallback: group.icon,
                t: 1,
                fill: open ? 1 : 0,
                color: p.slate,
                cutout: p.surface,
              )
                  : Icon(group.icon, size: 17, color: p.slate),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  group.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: p.slate,
                  ),
                ),
              ),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                child: Icon(LucideIcons.chevronDown,
                    size: 16, color: p.slate),
              ),
            ],
          )
              : Center(
            child: group.id == 'library'
                ? _MenuGlyph(
              kind: 'library',
              fallback: group.icon,
              t: 1,
              fill: open ? 1 : 0,
              color: p.slate,
              cutout: p.surface,
            )
                : Icon(group.icon, size: 20, color: p.slate),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: group.label,
      child: expanded ? tile : Tooltip(message: group.label, child: tile),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.palette});
  final _Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: palette.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: const Text(
        'D',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _IconGhostButton extends StatelessWidget {
  const _IconGhostButton({
    required this.icon,
    required this.palette,
    required this.onTap,
    this.tooltip,
  });
  final IconData icon;
  final _Palette palette;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 17, color: palette.slate),
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _SidebarItem
// ═══════════════════════════════════════════════════════════════════════════

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.expanded,
    required this.isActive,
    required this.palette,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool expanded;
  final bool isActive;
  final _Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = Stack(
      children: [
        Material(
          color: isActive ? palette.primaryBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            hoverColor: palette.slate.withValues(alpha: 0.06),
            splashColor: palette.primary.withValues(alpha: 0.08),
            child: Container(
              height: 38,
              padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
              child: expanded
                  ? Row(
                children: [
                  icon == LucideIcons.library
                      ? _MenuGlyph(
                    kind: 'library',
                    fallback: icon,
                    t: 1,
                    fill: isActive ? 1 : 0,
                    color: isActive
                        ? palette.primaryHover
                        : palette.slate,
                    cutout: palette.surface,
                  )
                      : Icon(
                    isActive ? activeIcon : icon,
                    size: 18,
                    color: isActive
                        ? palette.primaryHover
                        : palette.slate,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                        isActive ? FontWeight.w600 : FontWeight.w500,
                        color:
                        isActive ? palette.primaryInk : palette.ink,
                      ),
                    ),
                  ),
                ],
              )
                  : Center(
                child: icon == LucideIcons.library
                    ? _MenuGlyph(
                  kind: 'library',
                  fallback: icon,
                  t: 1,
                  fill: isActive ? 1 : 0,
                  color: isActive
                      ? palette.primaryHover
                      : palette.slate,
                  cutout: palette.surface,
                )
                    : Icon(
                  isActive ? activeIcon : icon,
                  size: 20,
                  color: isActive
                      ? palette.primaryHover
                      : palette.slate,
                ),
              ),
            ),
          ),
        ),
        // Ribbon on the leading edge — the sidebar's version of "you are here"
        if (isActive)
          const PositionedDirectional(
            start: -6,
            top: 9,
            child: DbRibbon.vertical(),
          ),
      ],
    );

    return Semantics(
      selected: isActive,
      button: true,
      label: label,
      child: expanded ? item : Tooltip(message: label, child: item),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _ThemeToggle — Light / Dark / System (React ThemeToggle.jsx)
// ═══════════════════════════════════════════════════════════════════════════

class _ThemeToggle extends StatefulWidget {
  const _ThemeToggle({required this.palette, required this.expanded});
  final _Palette palette;
  final bool expanded;

  @override
  State<_ThemeToggle> createState() => _ThemeToggleState();
}

class _ThemeToggleState extends State<_ThemeToggle> {
  int _mode = 2; // 0=light, 1=dark, 2=system

  List<_ThemeItem> _items(BuildContext context) => [
    _ThemeItem(
        id: 0,
        icon: LucideIcons.sun,
        label: context.t('settings.themeLight')),
    _ThemeItem(
        id: 1,
        icon: LucideIcons.moon,
        label: context.t('settings.themeDark')),
    _ThemeItem(
        id: 2,
        icon: LucideIcons.monitor,
        label: context.t('settings.themeSystem')),
  ];

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.line, width: 1)),
      ),
      child: widget.expanded
          ? Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: p.paper,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: _items(context).map((it) {
            final active = it.id == _mode;
            return Expanded(
              child: Tooltip(
                message: it.label,
                child: Material(
                  color: active ? p.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => setState(() => _mode = it.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Icon(
                        it.icon,
                        size: 15,
                        color: active ? p.ink : p.slate,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      )
          : Center(
        child: _IconGhostButton(
          icon: _items(context)[_mode].icon,
          palette: p,
          onTap: () => setState(
                  () => _mode = (_mode + 1) % _items(context).length),
          tooltip: 'Theme: ${_items(context)[_mode].label}',
        ),
      ),
    );
  }
}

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

class _MobileDrawer extends StatefulWidget {
  const _MobileDrawer({
    required this.palette,
    required this.onNavigate,
    required this.currentRoute,
  });
  final _Palette palette;
  final ValueChanged<String> onNavigate;
  final String currentRoute;

  @override
  State<_MobileDrawer> createState() => _MobileDrawerState();
}

class _MobileDrawerState extends State<_MobileDrawer> {
  static const _prefsKey = 'daybook:nav-groups';
  Set<String> _open = {
    ...(_drawerOpenCache ?? const {'languages', 'school'})
  };
  bool _instant = false;

  @override
  void initState() {
    super.initState();
    if (_drawerOpenCache == null) _hydrate();
  }

  Future<void> _hydrate() async {
    await _preloadDrawerOpenGroups();
    final saved = _drawerOpenCache;
    if (!mounted || saved == null || setEquals(saved, _open)) return;
    setState(() {
      _open = {...saved};
      _instant = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _instant = false);
  }

  Future<void> _saveOpen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_open.toList()));
    } catch (_) {}
  }

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_open.contains(id)) {
        _open.remove(id);
      } else {
        _open.add(id);
      }
      _drawerOpenCache = {..._open};
    });
    _saveOpen();
  }

  _Palette get p => widget.palette;

  bool _isActive(String route) =>
      _activeMenuRoute(context, widget.currentRoute) == route;

  void _go(String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    if (_shellSections.contains(route)) {
      widget.onNavigate(route);
    } else {
      navigator.pushNamed(route);
    }
  }

  void _goUtility(String route) {
    if (route == '/support') {
      final navigator = Navigator.of(context);
      final parentContext = navigator.context;
      navigator.pop();
      showSupportSheet(parentContext);
      return;
    }
    _go(route);
  }

  void _openLegal(String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => LegalScreen(slug: route.replaceFirst('/legal/', '')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final width = math.min(mq.size.width * 0.86, 340.0);

    // Tabs and profile avatar already expose these routes on mobile.
    const bottomTabRoutes = {
      '/dashboard',
      '/learn',
      '/school',
      '/chat',
      '/profile'
    };
    const avatarHeaderRoutes = {'/settings'};
    final groups = [
      for (final group in _navGroups(context))
        _NavGroup(
          id: group.id,
          label: group.label,
          icon: group.icon,
          items: [
            for (final item in group.items)
              if (!bottomTabRoutes.contains(item.route)) item,
          ],
        ),
    ].where((group) => group.items.isNotEmpty).toList();
    final utilityLinks = [
      for (final link in _standaloneLinks(context))
        if (!bottomTabRoutes.contains(link.route) &&
            !avatarHeaderRoutes.contains(link.route))
          link,
    ];

    return Drawer(
      width: width,
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius:
        BorderRadiusDirectional.horizontal(end: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _DrawerProfileHeader(
              palette: p,
              onOpenProfile: () => _go('/profile'),
              onOpenSettings: () => _go('/settings'),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(12, 0, 12, mq.padding.bottom + 20),
                children: [
                  _DrawerLabel(palette: p, text: context.t('nav.explore')),
                  for (final g in groups) ...[
                    if (g.items.length == 1)
                      _DrawerCard(
                        palette: p,
                        children: [
                          _DrawerItem(
                            palette: p,
                            icon: g.items.first.icon,
                            label: g.items.first.label,
                            tile: true,
                            active: _isActive(g.items.first.route),
                            onTap: () => _go(g.items.first.route),
                          ),
                        ],
                      )
                    else
                      _DrawerGroup(
                        palette: p,
                        group: g,
                        open: _open.contains(g.id),
                        animate: !_instant,
                        isActive: _isActive,
                        onToggle: () => _toggle(g.id),
                        onTapItem: _go,
                      ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                  for (final link in utilityLinks) ...[
                    _DrawerCard(
                      palette: p,
                      children: [
                        _DrawerItem(
                          palette: p,
                          icon: link.icon,
                          activeIcon: link.activeIcon,
                          label: link.label,
                          tile: true,
                          active: _isActive(link.route),
                          onTap: () => _goUtility(link.route),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                  _DrawerCard(
                    palette: p,
                    children: [
                      _DrawerItem(
                        palette: p,
                        icon: LucideIcons.logOut,
                        label:
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'تسجيل الخروج'
                            : 'Log out',
                        active: false,
                        tile: true,
                        onTap: () =>
                            _confirmSidebarLogout(context, drawer: true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            Divider(height: 1, color: p.line),
            Padding(
              padding: EdgeInsets.fromLTRB(12, 4, 12, mq.padding.bottom + 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (i, link) in _legalLinks(context).indexed) ...[
                        if (i > 0) Text('·', style: TextStyle(color: p.slate)),
                        TextButton(
                          onPressed: () => _openLegal(link.route),
                          style: TextButton.styleFrom(
                            foregroundColor: p.slate,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            link.label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Opacity(
                      opacity: 0.7,
                      child: const EryduDrawerLogo(compact: true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerProfileHeader extends StatelessWidget {
  const _DrawerProfileHeader({
    required this.palette,
    required this.onOpenProfile,
    required this.onOpenSettings,
  });
  final _Palette palette;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final user = context.watch<AuthProvider>().user;
    final name = user?.username ?? '';
    final email = user?.email ?? '';
    final avatarUrl = AppConfig.resolveAssetUrl(user?.avatar);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onOpenProfile,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      _DrawerAvatar(palette: p, name: name, url: avatarUrl),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? context.t('nav.profile') : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    email.isNotEmpty
                                        ? email
                                        : dayTr(context, 'drawer.viewProfile',
                                        'View profile'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: p.slate,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Directionality.of(context) ==
                                      TextDirection.rtl
                                      ? LucideIcons.chevronLeft
                                      : LucideIcons.chevronRight,
                                  size: 14,
                                  color: p.slate,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.t('nav.settings'),
            onPressed: onOpenSettings,
            icon: Icon(LucideIcons.settings, size: 20, color: p.slate),
          ),
          PopupMenuButton<ThemeMode>(
            tooltip: Localizations.localeOf(context).languageCode == 'ar' ? 'المظهر' : 'Appearance',
            initialValue: context.watch<AppSettingsProvider>().themeMode,
            onSelected: (mode) {
              HapticFeedback.selectionClick();
              context.read<AppSettingsProvider>().setThemeMode(mode);
            },
            icon: Icon(
              switch (context.watch<AppSettingsProvider>().themeMode) {
                ThemeMode.dark => LucideIcons.moon,
                ThemeMode.light => LucideIcons.sun,
                ThemeMode.system => LucideIcons.monitor,
              },
              size: 20, color: p.slate,
            ),
            itemBuilder: (context) {
              final ar = Localizations.localeOf(context).languageCode == 'ar';
              final selected = context.read<AppSettingsProvider>().themeMode;
              return [
                for (final option in [
                  (mode: ThemeMode.dark, label: ar ? 'داكن' : 'Dark'),
                  (mode: ThemeMode.light, label: ar ? 'فاتح' : 'Light'),
                  (mode: ThemeMode.system, label: ar ? 'النظام' : 'System'),
                ])
                  CheckedPopupMenuItem<ThemeMode>(value: option.mode,
                    checked: selected == option.mode, child: Text(option.label)),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _DrawerAvatar extends StatelessWidget {
  const _DrawerAvatar({
    required this.palette,
    required this.name,
    required this.url,
  });
  final _Palette palette;
  final String name;
  final String? url;

  static const double _size = 50;

  @override
  Widget build(BuildContext context) {
    final tone = DayTone.avatarFor(name);
    final initial = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(tone, Colors.white, 0.22)!, tone],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.primary, DayTone.teal],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(shape: BoxShape.circle, color: palette.paper),
        child: ClipOval(
          child: SizedBox(
            width: _size,
            height: _size,
            child: (url != null && url!.isNotEmpty)
                ? Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => initial,
            )
                : initial,
          ),
        ),
      ),
    );
  }
}

class _DrawerLabel extends StatelessWidget {
  const _DrawerLabel({required this.palette, required this.text});
  final _Palette palette;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 18, 8, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: palette.slate,
        ),
      ),
    );
  }
}

class _DrawerCard extends StatelessWidget {
  const _DrawerCard({required this.palette, required this.children});
  final _Palette palette;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: palette.line, indent: 56),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _DrawerGroup extends StatefulWidget {
  const _DrawerGroup({
    required this.palette,
    required this.group,
    required this.open,
    required this.isActive,
    required this.onToggle,
    required this.onTapItem,
    this.animate = true,
  });
  final _Palette palette;
  final _NavGroup group;
  final bool open;
  final bool animate;
  final bool Function(String route) isActive;
  final VoidCallback onToggle;
  final ValueChanged<String> onTapItem;

  @override
  State<_DrawerGroup> createState() => _DrawerGroupState();
}

class _DrawerGroupState extends State<_DrawerGroup>
    with TickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: widget.open ? 1 : 0,
  );

  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant _DrawerGroup old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) {
      if (!widget.animate) {
        _fill.value = widget.open ? 1 : 0;
        return;
      }
      widget.open ? _fill.forward() : _fill.reverse();
      final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!reduce) _play.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final g = widget.group;
    final open = widget.open;
    final hasActive = g.items.any((i) => widget.isActive(i.route));
    final d = widget.animate ? 1 : 0;

    return AnimatedContainer(
      duration: Duration(milliseconds: 200 * d),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: open ? p.primary.withValues(alpha: 0.25) : p.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            label: g.label,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onToggle,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Row(
                    children: [
                      AnimatedBuilder(
                        animation: Listenable.merge([_fill, _play]),
                        builder: (_, __) {
                          final f = Curves.easeInOut.transform(_fill.value);
                          return _MenuGlyph(
                            kind: g.id,
                            fallback: g.icon,
                            t: _play.value,
                            fill: f,
                            color: Color.lerp(p.slate, p.primary, f)!,
                            cutout: p.surface,
                          );
                        },
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          g.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: p.ink,
                          ),
                        ),
                      ),
                      if (!open && hasActive) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: p.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: Duration(milliseconds: 220 * d),
                        curve: Curves.easeOutCubic,
                        child: Icon(LucideIcons.chevronDown,
                            size: 18, color: p.slate),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: Duration(milliseconds: 240 * d),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Divider(height: 1, color: p.line),
                const SizedBox(height: 4),
                for (final item in g.items)
                  _DrawerItem(
                    palette: p,
                    icon: item.icon,
                    activeIcon: item.activeIcon,
                    label: item.label,
                    active: widget.isActive(item.route),
                    onTap: () => widget.onTapItem(item.route),
                  ),
                const SizedBox(height: 4),
              ],
            )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.palette,
    required this.icon,
    this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.tile = false,
  });
  final _Palette palette;
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool tile;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final row = Material(
      color: active ? p.primaryBg : Colors.transparent,
      borderRadius: BorderRadius.circular(tile ? 0 : 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(tile ? 0 : 12),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: tile ? 14 : 10,
            vertical: tile ? 12 : 9,
          ),
          child: Row(
            children: [
              SizedBox(
                width: tile ? 24 : 32,
                child: icon == LucideIcons.library
                    ? _MenuGlyph(
                  kind: 'library',
                  fallback: icon,
                  t: 1,
                  fill: active ? 1 : 0,
                  color: active ? p.primary : p.slate,
                  cutout: p.surface,
                )
                    : Icon(
                  active ? (activeIcon ?? icon) : icon,
                  size: tile ? 22 : 19,
                  color: active ? p.primary : p.slate,
                ),
              ),
              SizedBox(width: tile ? 14 : 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: tile ? 15 : 14.5,
                    fontWeight:
                    tile || active ? FontWeight.w700 : FontWeight.w600,
                    color: active ? p.primary : p.ink,
                  ),
                ),
              ),
              if (active)
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: p.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      selected: active,
      button: true,
      label: label,
      child: tile
          ? row
          : Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: row,
      ),
    );
  }
}

class _MenuGlyph extends StatelessWidget {
  const _MenuGlyph({
    required this.kind,
    required this.fallback,
    required this.t,
    required this.fill,
    required this.color,
    required this.cutout,
  });
  final String kind;
  final IconData fallback;
  final double t;
  final double fill;
  final Color color;
  final Color cutout;

  static const _kinds = {
    'languages',
    'library',
    'school',
    'learning',
    'practice',
    'play',
    'progress',
    'life',
    'people',
  };

  @override
  Widget build(BuildContext context) {
    // Share the EXACT same vector painter as the bottom navigation tabs.
    if (kind == 'languages' || kind == 'learning' || kind == 'school') {
      return SizedBox(
        width: 24,
        height: 24,
        child: _TabGlyph(
          glyph: kind == 'school' ? _Glyph.cap : _Glyph.book,
          t: t,
          fill: fill,
          press: 0,
          color: color,
          cutout: cutout,
        ),
      );
    }
    if (!_kinds.contains(kind)) return Icon(fallback, size: 22, color: color);
    return SizedBox(
      width: 24,
      height: 24,
      child: CustomPaint(
        painter: _MenuGlyphPainter(
          kind: kind,
          t: t,
          fill: fill,
          color: color,
          cutout: cutout,
        ),
      ),
    );
  }
}

class _MenuGlyphPainter extends CustomPainter {
  _MenuGlyphPainter({
    required this.kind,
    required this.t,
    required this.fill,
    required this.color,
    required this.cutout,
  });
  final String kind;
  final double t;
  final double fill;
  final Color color;
  final Color cutout;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);
  static double _arc(double t) => math.sin(math.pi * t);
  static double _damp(double t, [double cycles = 2.5]) =>
      math.sin(t * cycles * math.pi) * (1 - t);

  Paint _stroke(Color c, [double w = 1.8]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;
  Paint _paint(Color c) => Paint()
    ..style = PaintingStyle.fill
    ..color = c;

  Color get _body => color.withValues(alpha: color.a * fill);
  Color get _detail => Color.lerp(color, cutout, fill)!;

  static Path _partial(Path p, double f) {
    final out = Path();
    for (final m in p.computeMetrics()) {
      out.addPath(m.extractPath(0, m.length * f), Offset.zero);
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    switch (kind) {
      case 'languages':
      case 'library':
      case 'learning':
        _books(canvas);
        break;
      case 'school':
        _school(canvas);
        break;
      case 'practice':
        _dumbbell(canvas);
        break;
      case 'play':
        _gamepad(canvas);
        break;
      case 'progress':
        _trend(canvas);
        break;
      case 'life':
        _grid(canvas);
        break;
      case 'people':
        _people(canvas);
        break;
    }
  }

  void _books(Canvas c) {
    c.drawLine(
        const Offset(2.5, 21.2), const Offset(21.5, 21.2), _stroke(color));
    final books = [
      const Rect.fromLTRB(3.5, 5.5, 7.5, 20.5),
      const Rect.fromLTRB(8.5, 3.5, 12.5, 20.5),
      const Rect.fromLTRB(14.2, 6.0, 18.2, 20.5),
    ];
    for (var i = 0; i < books.length; i++) {
      final a = 0.08 + 0.14 * i;
      final hop = -2.4 * _arc(_seg(t, a, a + 0.38));
      c.save();
      c.translate(0, hop);
      if (i == 2) {
        c.translate(14.2, 20.5);
        c.rotate(-0.28);
        c.translate(-14.2, -20.5);
      }
      final r = RRect.fromRectAndRadius(books[i], const Radius.circular(1.2));
      c.drawRRect(r, _paint(_body));
      c.drawRRect(r, _stroke(color));
      final y = books[i].top + 3;
      c.drawLine(Offset(books[i].left + 1.2, y),
          Offset(books[i].right - 1.2, y), _stroke(_detail, 1.4));
      c.restore();
    }
  }

  void _school(Canvas c) {
    // An animated mortarboard: the cap rises as the group expands.
    final rise = -2.1 * _arc(_seg(t, 0.0, 0.65));
    c.save();
    c.translate(0, rise);
    final cap = Path()
      ..moveTo(2, 9)
      ..lineTo(12, 4)
      ..lineTo(22, 9)
      ..lineTo(12, 14)
      ..close();
    c.drawPath(cap, _paint(_body));
    c.drawPath(cap, _stroke(color, 1.6));
    c.drawPath(
        Path()
          ..moveTo(6, 12)
          ..lineTo(6, 17)
          ..quadraticBezierTo(12, 21.5, 18, 17)
          ..lineTo(18, 12),
        _stroke(color, 1.6));
    c.drawLine(const Offset(21, 10), const Offset(21, 17), _stroke(color, 1.5));
    c.drawCircle(const Offset(21, 18.4), 1.35 + 0.35 * _arc(_seg(t, 0.3, 0.8)),
        _paint(color));
    c.restore();
  }

  void _dumbbell(Canvas c) {
    final lift = _arc(_seg(t, 0.0, 0.55));
    final wob = _damp(_seg(t, 0.25, 1.0), 2);
    c.save();
    c.translate(12, 12);
    c.translate(0, -3.2 * lift);
    c.rotate(0.2 * wob);
    c.translate(-12, -12);
    c.drawLine(const Offset(7, 12), const Offset(17, 12), _stroke(color, 2.2));
    for (final r in const [
      Rect.fromLTRB(4, 7, 7.2, 17),
      Rect.fromLTRB(16.8, 7, 20, 17),
      Rect.fromLTRB(1.8, 9.5, 4, 14.5),
      Rect.fromLTRB(20, 9.5, 22.2, 14.5),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(1.2));
      c.drawRRect(rr, _paint(_body));
      c.drawRRect(rr, _stroke(color));
    }
    c.restore();
  }

  void _gamepad(Canvas c) {
    final wig = _damp(_seg(t, 0.0, 0.8), 2.5);
    c.save();
    c.translate(12, 13);
    c.rotate(0.12 * wig);
    c.translate(-12, -13);
    final body = RRect.fromRectAndRadius(
        const Rect.fromLTRB(2.5, 7.5, 21.5, 18.5), const Radius.circular(5));
    c.drawRRect(body, _paint(_body));
    c.drawRRect(body, _stroke(color));
    c.drawLine(const Offset(6, 13), const Offset(10, 13), _stroke(_detail));
    c.drawLine(const Offset(8, 11), const Offset(8, 15), _stroke(_detail));
    final b1 = 1 - 0.55 * _arc(_seg(t, 0.15, 0.4));
    final b2 = 1 - 0.55 * _arc(_seg(t, 0.35, 0.6));
    c.drawCircle(const Offset(15.5, 11.8), 1.25 * b1, _paint(_detail));
    c.drawCircle(const Offset(18.2, 14.3), 1.25 * b2, _paint(_detail));
    c.restore();
  }

  void _trend(Canvas c) {
    final line = Path()
      ..moveTo(3, 17)
      ..lineTo(9, 11)
      ..lineTo(13, 15)
      ..lineTo(21, 7);
    final area = Path.from(line)
      ..lineTo(21, 21)
      ..lineTo(3, 21)
      ..close();
    c.drawPath(area, _paint(color.withValues(alpha: color.a * 0.18 * fill)));
    final drawn = Curves.easeOutCubic.transform(_seg(t, 0.0, 0.6));
    c.drawPath(_partial(line, drawn), _stroke(color, 2));
    if (drawn > 0.95) {
      final pop = 1 + 0.35 * _arc(_seg(t, 0.6, 0.9));
      c.save();
      c.translate(21, 7);
      c.scale(pop, pop);
      c.translate(-21, -7);
      c.drawPath(
        Path()
          ..moveTo(16, 7)
          ..lineTo(21, 7)
          ..lineTo(21, 12),
        _stroke(color, 2),
      );
      c.restore();
    }
  }

  void _grid(Canvas c) {
    const rects = [
      Rect.fromLTRB(3, 3, 10.5, 10.5),
      Rect.fromLTRB(13.5, 3, 21, 10.5),
      Rect.fromLTRB(13.5, 13.5, 21, 21),
      Rect.fromLTRB(3, 13.5, 10.5, 21),
    ];
    for (var i = 0; i < rects.length; i++) {
      final a = 0.08 + 0.12 * i;
      final pop = 1 + 0.2 * _arc(_seg(t, a, a + 0.35));
      final r = rects[i];
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.scale(pop, pop);
      c.translate(-r.center.dx, -r.center.dy);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(2));
      c.drawRRect(rr, _paint(_body));
      c.drawRRect(rr, _stroke(color));
      c.restore();
    }
  }

  void _people(Canvas c) {
    final hopBack = -1.8 * _arc(_seg(t, 0.25, 0.65));
    c.save();
    c.translate(0, hopBack);
    final backShoulders = Path()
      ..moveTo(13, 19.5)
      ..cubicTo(13.6, 15.8, 15.1, 14.3, 17, 14.3)
      ..cubicTo(18.9, 14.3, 20.4, 15.8, 21, 19.5);
    c.drawPath(Path.from(backShoulders)..close(), _paint(_body));
    c.drawPath(backShoulders, _stroke(color));
    c.drawCircle(const Offset(17, 8.6), 2.6, _paint(_body));
    c.drawCircle(const Offset(17, 8.6), 2.6, _stroke(color));
    c.restore();

    final hopFront = -2.2 * _arc(_seg(t, 0.0, 0.4));
    final frontFill = Color.lerp(cutout, color, fill)!;
    c.save();
    c.translate(0, hopFront);
    final frontShoulders = Path()
      ..moveTo(3, 20.5)
      ..cubicTo(3.7, 16, 6, 14, 9, 14)
      ..cubicTo(12, 14, 14.3, 16, 15, 20.5);
    c.drawPath(Path.from(frontShoulders)..close(), _paint(frontFill));
    c.drawPath(frontShoulders, _stroke(_detail.withValues(alpha: 1)));
    c.drawCircle(const Offset(9, 8.4), 3.2, _paint(frontFill));
    c.drawCircle(const Offset(9, 8.4), 3.2, _stroke(_detail));
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuGlyphPainter o) =>
      o.t != t ||
          o.fill != fill ||
          o.color != color ||
          o.cutout != cutout ||
          o.kind != kind;
}
