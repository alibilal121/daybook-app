import 'package:flutter/material.dart';
import '../../core/i18n/l10n.dart';

/// Mirrors React's searchIndex.js — one entry per navigable destination.
class SearchEntry {
  const SearchEntry({
    required this.label,
    required this.section,
    required this.route,
    this.keywords = '',
  });
  final String label;
  final String section;
  final String route;
  final String keywords;
}

List<SearchEntry> kSearchIndex(BuildContext context) => [
      // ── Learn ──
      SearchEntry(
          label: context.t('search.learnOverview'),
          section: context.t('nav.learn'),
          route: '/learn',
          keywords: 'courses lessons overview'),
      SearchEntry(
          label: context.t('learn.vocabulary'),
          section: context.t('nav.learn'),
          route: '/learn/vocabulary',
          keywords: 'words saved'),
      SearchEntry(
          label: context.t('learn.stories'),
          section: context.t('nav.learn'),
          route: '/learn/stories',
          keywords: 'read listen'),
      SearchEntry(
          label: context.t('nav.achievements'),
          section: context.t('nav.learn'),
          route: '/learn/achievements',
          keywords: 'badges'),
      // No "Guidebook" entry here: /guidebook requires a specific unitId/
      // unitTitle (see app.dart's case and GuidebookScreen's required
      // non-nullable unitId param) that a global search can't supply — pushing
      // it with no arguments throws ("type 'Null' is not a subtype of type
      // 'String'") instead of opening anything.

      // ── School ──
      SearchEntry(
          label: context.t('nav.school'),
          section: context.t('nav.school'),
          route: '/school',
          keywords: 'curriculum grade subject'),
      SearchEntry(
          label: context.t('nav.review'),
          section: context.t('nav.school'),
          route: '/school/review',
          keywords: 'srs spaced repetition'),
      SearchEntry(
          label: context.t('school.mastery'),
          section: context.t('nav.school'),
          route: '/school/mastery',
          keywords: 'skills progress'),
      SearchEntry(
          label: context.t('page.mockExams'),
          section: context.t('nav.school'),
          route: '/school/mock-exams',
          keywords: 'test assessment'),
      SearchEntry(
          label: context.t('page.examHistory'),
          section: context.t('nav.school'),
          route: '/school/exam-history',
          keywords: 'past results'),

      // ── Practice ──
      SearchEntry(
          label: context.t('practice.mistakes'),
          section: context.t('nav.practice'),
          route: '/practice/mistakes',
          keywords: 'wrong review'),
      SearchEntry(
          label: context.t('practice.matchMadness'),
          section: context.t('nav.practice'),
          route: '/practice/match',
          keywords: 'pairs game'),
      SearchEntry(
          label: context.t('practice.roleplay'),
          section: context.t('nav.practice'),
          route: '/practice/roleplay',
          keywords: 'dialogue conversation'),
      SearchEntry(
          label: context.t('practice.speaking'),
          section: context.t('nav.practice'),
          route: '/practice/speaking',
          keywords: 'record audio'),
      SearchEntry(
          label: context.t('page.radio'),
          section: context.t('nav.practice'),
          route: '/practice/radio',
          keywords: 'listen audio episodes'),
      SearchEntry(
          label: context.t('page.sideQuests'),
          section: context.t('nav.practice'),
          route: '/practice/quests',
          keywords: 'challenges xp'),

      // ── Play ──
      SearchEntry(
          label: context.t('nav.adventure'),
          section: context.t('nav.play'),
          route: '/adventure',
          keywords: 'map world game'),
      SearchEntry(
          label: context.t('nav.quests'),
          section: context.t('nav.play'),
          route: '/adventure/quests',
          keywords: 'log active'),
      SearchEntry(
          label: context.t('page.inventory'),
          section: context.t('nav.play'),
          route: '/adventure/inventory',
          keywords: 'items cosmetic'),
      SearchEntry(
          label: context.t('page.passport'),
          section: context.t('nav.play'),
          route: '/adventure/passport',
          keywords: 'progress summary'),
      SearchEntry(
          label: context.t('nav.leaderboard'),
          section: context.t('nav.play'),
          route: '/gamification/leaderboard',
          keywords: 'rank league'),
      SearchEntry(
          label: context.t('nav.shop'),
          section: context.t('nav.play'),
          route: '/gamification/shop',
          keywords: 'buy gems cosmetics'),
      SearchEntry(
          label: context.t('game.quests'),
          section: context.t('nav.play'),
          route: '/gamification/quests',
          keywords: 'daily'),

      // ── Life ──
      // '/body', '/ledger', '/work', '/widgets' are not standalone pushable
      // routes — they only exist as tabs swapped inside DashboardScreen's own
      // shell (see dashboard_screen.dart's `_shellSections` / `onNavigate`).
      // app.dart's onGenerateRoute has no case for them and there is no
      // onUnknownRoute handler, so Navigator.pushNamed(context, '/body') from
      // here used to throw. Route to '/dashboard' instead so the tap actually
      // lands somewhere instead of crashing; from there the user can pick the
      // Life tab manually.
      SearchEntry(
          label: context.t('page.body'),
          section: context.t('nav.life'),
          route: '/dashboard',
          keywords: 'health meds water sleep'),
      SearchEntry(
          label: context.t('page.ledger'),
          section: context.t('nav.life'),
          route: '/dashboard',
          keywords: 'money finance'),
      SearchEntry(
          label: context.t('nav.work'),
          section: context.t('nav.life'),
          route: '/dashboard',
          keywords: 'tasks'),
      SearchEntry(
          label: context.t('page.widgets'),
          section: context.t('nav.life'),
          route: '/dashboard',
          keywords: 'dashboard'),

      // ── People ──
      SearchEntry(
          label: context.t('nav.social'),
          section: context.t('nav.people'),
          route: '/social',
          keywords: 'friends'),
      SearchEntry(
          label: context.t('auto.friends'),
          section: context.t('nav.people'),
          route: '/social/friends',
          keywords: 'add people'),
      SearchEntry(
          label: context.t('page.feed'),
          section: context.t('nav.people'),
          route: '/social/feed',
          keywords: 'activity updates'),

      // ── Chat ──
      SearchEntry(
          label: context.t('nav.chat'),
          section: context.t('nav.chat'),
          route: '/chat',
          keywords: 'messages conversations'),
      SearchEntry(
          label: context.t('auto.new_chat'),
          section: context.t('nav.chat'),
          route: '/chat/new',
          keywords: 'start'),
      SearchEntry(
          label: context.t('auto.new_group'),
          section: context.t('nav.chat'),
          route: '/chat/group',
          keywords: 'create group'),
      SearchEntry(
          label: context.t('chat.searchMessages'),
          section: context.t('nav.chat'),
          route: '/chat/search',
          keywords: 'find text'),
      SearchEntry(
          label: context.t('chat.starredMessages'),
          section: context.t('nav.chat'),
          route: '/chat/starred',
          keywords: 'saved'),

      // ── Library ──
      SearchEntry(
          label: context.t('nav.library'),
          section: context.t('nav.library'),
          route: '/marketplace/library',
          keywords: 'purchased books'),

      // ── Profile & settings ──
      SearchEntry(
          label: context.t('nav.profile'),
          section: context.t('auto.account'),
          route: '/profile',
          keywords: 'me stats'),
      SearchEntry(
          label: context.t('nav.settings'),
          section: context.t('auto.account'),
          route: '/settings',
          keywords: 'preferences'),
      SearchEntry(
          label: context.t('settings.blockedUsers'),
          section: context.t('auto.account'),
          route: '/settings/blocked',
          keywords: 'privacy'),
      SearchEntry(
          label: context.t('admin.nav.security'),
          section: context.t('auto.account'),
          route: '/profile/security',
          keywords: '2fa password'),
      SearchEntry(
          label: context.t('nav.notifications'),
          section: context.t('auto.account'),
          route: '/notifications',
          keywords: 'alerts'),
    ];

List<SearchEntry> filterSearch(List<SearchEntry> index, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return index;
  return index.where((e) {
    final hay =
        '${e.label} ${e.section} ${e.keywords} ${e.route}'.toLowerCase();
    return hay.contains(q);
  }).toList();
}
