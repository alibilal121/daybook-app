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

part 'dashboard_appbar_and_nav.part.dart';
part 'dashboard_tab_glyphs.part.dart';
part 'dashboard_sidebar.part.dart';
part 'dashboard_sidebar_helpers.part.dart';
part 'dashboard_mobile_drawer.part.dart';
part 'dashboard_drawer_widgets.part.dart';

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
    const flags = {
      'Arabic': '🇮🇶',
      'Chinese': '🇨🇳',
      'English': '🇬🇧',
      'Spanish': '🇪🇸',
      'French': '🇫🇷',
      'German': '🇩🇪',
      'Japanese': '🇯🇵',
      'Korean': '🇰🇷',
      'Turkish': '🇹🇷'
    };
    const names = {
      'Arabic': 'العربية',
      'Chinese': 'الصينية',
      'English': 'الإنجليزية',
      'Spanish': 'الإسبانية',
      'French': 'الفرنسية',
      'German': 'الألمانية',
      'Japanese': 'اليابانية',
      'Korean': 'الكورية',
      'Turkish': 'التركية'
    };

    List<Map<String, dynamic>> entries = [];
    try {
      final data = await lp.savedCourseEnrollments();
      entries = (data['enrolled'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (error) {
      debugPrint('Saved courses unavailable: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context
              .t('ui.could_not_load_saved_courses_check_your_connection'))));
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
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, update) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.65),
            child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      child: Text(
                          ar
                              ? 'اللغات المحفوظة'
                              : context.t('ui.your_saved_languages'),
                          style: DbType.label.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.textMuted))),
                  for (final language in languages) ...[
                    ListTile(
                      dense: true,
                      minTileHeight: 48,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      leading: Text(flags[language] ?? '🌐',
                          style: const TextStyle(fontSize: 22)),
                      title: Text(ar ? names[language] ?? language : language,
                          style:
                              itemStyle.copyWith(fontWeight: FontWeight.w600)),
                      trailing: Icon(expanded == language
                          ? LucideIcons.chevronUp
                          : LucideIcons.chevronDown),
                      onTap: () => update(() =>
                          expanded = expanded == language ? null : language),
                    ),
                    if (expanded == language)
                      for (final course in entries
                          .where((row) => row['language'] == language))
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 18),
                          child: ListTile(
                            dense: true,
                            minTileHeight: 48,
                            contentPadding: const EdgeInsetsDirectional.only(
                                start: 12, end: 0),
                            selected: course['course_id']?.toString() ==
                                lp.learningCourseId,
                            selectedTileColor:
                                c.success.withValues(alpha: 0.08),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            titleTextStyle: itemStyle,
                            subtitleTextStyle: itemStyle.copyWith(
                                fontSize: 11, color: c.textMuted),
                            title: Text(course['name']?.toString() ??
                                course['course_id'].toString()),
                            subtitle: Text(ar && course['level'] == 'Beginner'
                                ? 'مبتدئ'
                                : course['level']?.toString() ?? ''),
                            trailing:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              if (course['course_id']?.toString() ==
                                  lp.learningCourseId)
                                Icon(LucideIcons.check,
                                    size: 17, color: c.success),
                              IconButton(
                                tooltip: ar
                                    ? 'إزالة من المحفوظات'
                                    : context.t('ui.remove_from_saved_courses'),
                                icon: Icon(LucideIcons.trash2,
                                    size: 17, color: c.textMuted),
                                onPressed: () async {
                                  final id = course['course_id']?.toString();
                                  if (id == null) return;
                                  final confirmed = await showDialog<bool>(
                                    context: sheetContext,
                                    builder: (dialogContext) => AlertDialog(
                                      title: Text(ar
                                          ? 'إزالة الدورة المحفوظة؟'
                                          : context
                                              .t('ui.remove_saved_course')),
                                      content: Text(ar
                                          ? 'إزالة هذه الدورة من المحفوظات؟ سيبقى تقدمك والدروس المكتملة محفوظة.'
                                          : context.t(
                                              'ui.remove_this_course_from_your_saved_list_your_completed_lessons_and_p')),
                                      actions: [
                                        TextButton(
                                            onPressed: () => Navigator.pop(
                                                dialogContext, false),
                                            child: Text(ar
                                                ? 'إلغاء'
                                                : context.t('adv.cancel'))),
                                        TextButton(
                                            onPressed: () => Navigator.pop(
                                                dialogContext, true),
                                            child: Text(ar
                                                ? 'إزالة'
                                                : context.t('common.remove'))),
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
                                      await prefs.remove(
                                          'learning_course_for_$language');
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
                                                row['language']?.toString() ??
                                                '')
                                            .where((value) => value.isNotEmpty)
                                            .toSet());
                                      languages.sort();
                                    });
                                  } catch (error) {
                                    if (sheetContext.mounted) {
                                      ScaffoldMessenger.of(sheetContext)
                                          .showSnackBar(SnackBar(
                                              content: Text(sheetContext.t(
                                                  'ui.could_not_remove_the_course_try_again'))));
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
                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(SnackBar(
                                          content: Text(context.t(
                                              'ui.could_not_open_this_course'))));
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
                    title: Text(
                        ar ? 'إضافة دورة' : context.t('ui.add_a_course'),
                        style: itemStyle.copyWith(
                            fontWeight: FontWeight.w700, color: c.success)),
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
