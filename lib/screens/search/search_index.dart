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

const kSearchIndex = <SearchEntry>[
  // ── Learn ──
  SearchEntry(label: 'Learn Overview', section: 'Learn', route: '/learn', keywords: 'courses lessons overview'),
  SearchEntry(label: 'Vocabulary', section: 'Learn', route: '/learn/vocabulary', keywords: 'words saved'),
  SearchEntry(label: 'Stories', section: 'Learn', route: '/learn/stories', keywords: 'read listen'),
  SearchEntry(label: 'Achievements', section: 'Learn', route: '/learn/achievements', keywords: 'badges'),
  SearchEntry(label: 'Guidebook', section: 'Learn', route: '/learn/guidebook', keywords: 'notes'),

  // ── School ──
  SearchEntry(label: 'School', section: 'School', route: '/school', keywords: 'curriculum grade subject'),
  SearchEntry(label: 'Review', section: 'School', route: '/school/review', keywords: 'srs spaced repetition'),
  SearchEntry(label: 'Mastery', section: 'School', route: '/school/mastery', keywords: 'skills progress'),
  SearchEntry(label: 'Mock exams', section: 'School', route: '/school/mock-exams', keywords: 'test assessment'),
  SearchEntry(label: 'Exam history', section: 'School', route: '/school/exam-history', keywords: 'past results'),

  // ── Practice ──
  SearchEntry(label: 'Practice', section: 'Practice', route: '/practice', keywords: 'exercises'),
  SearchEntry(label: 'Mistakes', section: 'Practice', route: '/practice/mistakes', keywords: 'wrong review'),
  SearchEntry(label: 'Match Madness', section: 'Practice', route: '/practice/match', keywords: 'pairs game'),
  SearchEntry(label: 'Roleplay', section: 'Practice', route: '/practice/roleplay', keywords: 'dialogue conversation'),
  SearchEntry(label: 'Speaking', section: 'Practice', route: '/practice/speaking', keywords: 'record audio'),
  SearchEntry(label: 'Radio', section: 'Practice', route: '/practice/radio', keywords: 'listen audio episodes'),
  SearchEntry(label: 'Side quests', section: 'Practice', route: '/practice/quests', keywords: 'challenges xp'),

  // ── Play ──
  SearchEntry(label: 'Adventure', section: 'Play', route: '/adventure', keywords: 'map world game'),
  SearchEntry(label: 'Quests', section: 'Play', route: '/adventure/quests', keywords: 'log active'),
  SearchEntry(label: 'Inventory', section: 'Play', route: '/adventure/inventory', keywords: 'items cosmetic'),
  SearchEntry(label: 'Passport', section: 'Play', route: '/adventure/passport', keywords: 'progress summary'),
  SearchEntry(label: 'Leaderboard', section: 'Play', route: '/gamification/leaderboard', keywords: 'rank league'),
  SearchEntry(label: 'Shop', section: 'Play', route: '/gamification/shop', keywords: 'buy gems cosmetics'),
  SearchEntry(label: 'Daily Quests', section: 'Play', route: '/gamification/quests', keywords: 'daily'),

  // ── Life ──
  SearchEntry(label: 'Body', section: 'Life', route: '/body', keywords: 'health meds water sleep'),
  SearchEntry(label: 'Ledger', section: 'Life', route: '/ledger', keywords: 'money finance'),
  SearchEntry(label: 'Work', section: 'Life', route: '/work', keywords: 'tasks'),
  SearchEntry(label: 'Widgets', section: 'Life', route: '/widgets', keywords: 'dashboard'),

  // ── People ──
  SearchEntry(label: 'Social', section: 'People', route: '/social', keywords: 'friends'),
  SearchEntry(label: 'Friends', section: 'People', route: '/social/friends', keywords: 'add people'),
  SearchEntry(label: 'Feed', section: 'People', route: '/social/feed', keywords: 'activity updates'),

  // ── Chat ──
  SearchEntry(label: 'Chat', section: 'Chat', route: '/chat', keywords: 'messages conversations'),
  SearchEntry(label: 'New chat', section: 'Chat', route: '/chat/new', keywords: 'start'),
  SearchEntry(label: 'New group', section: 'Chat', route: '/chat/group', keywords: 'create group'),
  SearchEntry(label: 'Search messages', section: 'Chat', route: '/chat/search', keywords: 'find text'),
  SearchEntry(label: 'Starred messages', section: 'Chat', route: '/chat/starred', keywords: 'saved'),

  // ── Marketplace ──
  SearchEntry(label: 'Marketplace', section: 'Marketplace', route: '/marketplace', keywords: 'books buy'),
  SearchEntry(label: 'Library', section: 'Marketplace', route: '/marketplace/library', keywords: 'purchased'),
  SearchEntry(label: 'Wishlist', section: 'Marketplace', route: '/marketplace/wishlist', keywords: 'saved'),
  SearchEntry(label: 'Categories', section: 'Marketplace', route: '/marketplace/categories', keywords: 'browse'),
  SearchEntry(label: 'Teachers', section: 'Marketplace', route: '/marketplace/teachers', keywords: 'creators authors'),
  SearchEntry(label: 'Bundles', section: 'Marketplace', route: '/marketplace/bundles', keywords: 'packs'),

  // ── Profile & settings ──
  SearchEntry(label: 'Profile', section: 'Account', route: '/profile', keywords: 'me stats'),
  SearchEntry(label: 'Settings', section: 'Account', route: '/settings', keywords: 'preferences'),
  SearchEntry(label: 'Blocked users', section: 'Account', route: '/settings/blocked', keywords: 'privacy'),
  SearchEntry(label: 'Security', section: 'Account', route: '/profile/security', keywords: '2fa password'),
  SearchEntry(label: 'Notifications', section: 'Account', route: '/notifications', keywords: 'alerts'),
];

List<SearchEntry> filterSearch(String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return kSearchIndex;
  return kSearchIndex.where((e) {
    final hay = '${e.label} ${e.section} ${e.keywords} ${e.route}'.toLowerCase();
    return hay.contains(q);
  }).toList();
}
