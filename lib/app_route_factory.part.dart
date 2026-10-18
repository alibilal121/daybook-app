part of 'app.dart';

// Extracted from MaterialApp.onGenerateRoute without modifying any route.
Route<dynamic>? generateAppRoute(RouteSettings settings) {
  // React-parity URLs are normalized independently of UI routes.
  final effectiveSettings = canonicalizeRouteSettings(settings);

  // URL lesson links (Home continue, notifications, review) use the same
  // authored lesson player as the book list, with its existing offline fallback.
  final nameStr = effectiveSettings.name ?? '';
  final uri = Uri.tryParse(nameStr);
  final parts = uri?.pathSegments ?? const <String>[];
  if (parts.length == 3 &&
      parts[0] == 'school' &&
      parts[1] == 'lessons' &&
      parts[2].isNotEmpty &&
      parts[2] != 'webview') {
    return MaterialPageRoute(
      builder: (_) => LessonWebViewScreen(lessonId: parts[2]),
    );
  }

  switch (effectiveSettings.name) {
    case '/forgot-password':
      return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
    case '/reset-password':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => ResetPasswordScreen(
          token: args['token'] as String,
        ),
      );
    case '/login':
      return MaterialPageRoute(builder: (_) => const LoginScreen());
    case '/register':
      return MaterialPageRoute(builder: (_) => const RegisterScreen());
    case '/school':
      return MaterialPageRoute(
        // SchoolHomeScreen has no Scaffold of its own (it lives inside
        // the dashboard). Opened from a notification ("Purchase
        // confirmed" links to /school) it showed a black page with
        // yellow "no Material" underlines and no back button.
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              Localizations.localeOf(context).languageCode == 'ar'
                  ? 'المدرسة'
                  : context.t('nav.school'),
            ),
          ),
          body: const SchoolHomeScreen(),
        ),
      );
    case '/school/mock-exams':
      return MaterialPageRoute(builder: (_) => const MockExamListScreen());
    case '/school/exam-history':
      return MaterialPageRoute(builder: (_) => const AssessmentHistoryScreen());
    case '/school/mastery':
      return MaterialPageRoute(builder: (_) => const MasteryScreen());
    case '/school/review':
      return MaterialPageRoute(builder: (_) => const ReviewScreen());
    case '/school/downloads':
      return MaterialPageRoute(builder: (_) => const DownloadsScreen());
    case '/adventure/choose':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => ChooseStageScreen(
          baseCode: (args['baseCode'] ?? 'boy').toString(),
          locations:
              (args['locations'] as List?)?.cast<ChooseBook>() ?? const [],
          initialSelectedId: args['selectedId']?.toString(),
          rider: args['rider'] as RiderVariant?,
          onComplete: args['onComplete'] as void Function(String)?,
          onCancel: args['onCancel'] as void Function()?,
        ),
      );
    case '/adventure':
      return MaterialPageRoute(builder: (_) => const AdventureWorldScreen());
    case '/adventure/world':
      return MaterialPageRoute(builder: (_) => const AdventureWorldScreen());
    case '/adventure/select':
      return MaterialPageRoute(builder: (_) => const AvatarSelectScreen());
    case '/adventure/avatar':
      return MaterialPageRoute(builder: (_) => const AvatarCustomizeScreen());
    case '/adventure/inventory':
      return MaterialPageRoute(builder: (_) => const InventoryScreen());
    case '/adventure/quests':
      return MaterialPageRoute(builder: (_) => const QuestsScreen());
    case '/adventure/shelf':
      return MaterialPageRoute(builder: (_) => const AdventureShelfScreen());
    case '/adventure/book':
      final bookArgs =
          Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => BookMapScreen(
          bookId: bookArgs['bookId'].toString(),
        ),
      );
    case '/adventure/gate':
      final gateArgs =
          Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => GateChallengeScreen(
          lessonId: gateArgs['lessonId'].toString(),
          bookId: gateArgs['bookId']?.toString(),
        ),
      );
    case '/adventure/passport':
      return MaterialPageRoute(builder: (_) => const PassportScreen());
    case '/dashboard':
      return MaterialPageRoute(builder: (_) => const DashboardScreen());
    case '/learning':
      return MaterialPageRoute(builder: (_) => const CoursesScreen());
    case '/learn/downloads':
      return MaterialPageRoute(builder: (_) => const LearningDownloadsScreen());
    case '/units':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => UnitsScreen(courseId: args['courseId']),
      );
    case '/lessons':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => LessonsScreen(unitId: args['unitId']),
      );
    case '/exercise':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => ExerciseScreen(
          lessonId: args['lessonId'],
          lessonTitle: args['lessonTitle'],
          unitTitle: args['unitTitle'],
          legendary: args['legendary'] == true,
        ),
      );
    case '/result':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => ResultScreen(
          lessonId: args['lessonId'],
          xpEarned: args['xpEarned'] ?? 0,
          offlinePending: args['offlinePending'] == true,
          correctCount: args['correctCount'] ?? 0,
          totalCount: args['totalCount'] ?? 0,
          lessonTitle: args['lessonTitle'] ?? '',
          unitTitle: args['unitTitle'],
          bestCombo: args['bestCombo'] ?? 0,
          leveledUp: args['leveledUp'] == true,
          levelBefore: args['levelBefore'] ?? 1,
          levelAfter: args['levelAfter'] ?? 1,
          newAchievements: (args['newAchievements'] as List?)
                  ?.cast<Map<String, dynamic>>() ??
              const [],
        ),
      );
    case '/progress':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => ProgressScreen(
          courseId: args['courseId'],
          courseName: args['courseName'],
        ),
      );
    case '/achievements':
      return MaterialPageRoute(builder: (_) => const AchievementsScreen());
    case '/quests':
      return MaterialPageRoute(builder: (_) => const QuestBoardScreen());
    case '/gem-store':
      return MaterialPageRoute(builder: (_) => const GemStoreScreen());

    case '/learn':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        // CoursesScreen has no Scaffold/AppBar of its own — inside
        // DashboardScreen's shell (the bottom-nav "Learn" tab) it
        // relies on the shell's Scaffold for that. Reached directly
        // as a pushed route (e.g. CourseDetailScreen's "All
        // courses" globe button), it needs its own, or it renders
        // bare with no app bar/back button.
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(context.t('learn.courses'))),
          body: CoursesScreen(browse: args['browse'] == true),
        ),
      );
    case '/courses-picker':
      return MaterialPageRoute(
        builder: (_) => const LanguagePickerScreen(fromOnboarding: false),
      );
    case '/onboarding':
      return MaterialPageRoute(
        builder: (_) => const LanguagePickerScreen(fromOnboarding: true),
      );
    case '/stories':
      return MaterialPageRoute(builder: (_) => const StoriesScreen());
    case '/story':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => StoryReaderScreen(storyId: args['storyId']),
      );
    case '/vocabulary':
      return MaterialPageRoute(builder: (_) => const VocabularyScreen());
    case '/learn/hear-it':
      final hearArgs =
          Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => HearItScreen(
          initialQuery: hearArgs['q']?.toString(),
          initialLang: hearArgs['lang']?.toString(),
        ),
        settings: settings,
      );
    // Review hub. /learn/review, /school/review and /practice/mistakes
    // are the pre-hub URLs; they open the matching tab.
    case '/learn/review':
      final languageReviewArgs =
          Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => VocabReviewScreen(
          courseId: languageReviewArgs['courseId']?.toString(),
        ),
        settings: settings,
      );
    case '/review':
      final reviewArgs =
          Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => ReviewHubScreen(
          initialTab: ReviewHub.tabFor(reviewArgs['tab']?.toString()),
          courseId: reviewArgs['courseId']?.toString(),
        ),
        settings: settings,
      );
    case '/practice/roleplay/summary':
      return MaterialPageRoute(
        builder: (_) => const RoleplaySummaryScreen(),
        settings: settings,
      );
    case '/practice/roleplay/chat':
      return MaterialPageRoute(
        builder: (_) => const RoleplayChatScreen(),
        settings: settings,
      );
    case '/practice/roleplay':
      return MaterialPageRoute(builder: (_) => const RoleplayListScreen());
    case '/practice':
      return MaterialPageRoute(
          builder: (_) => const ReviewHubScreen(initialTab: 2));
    case '/practice/mistakes':
      return MaterialPageRoute(
          builder: (_) => const ReviewHubScreen(initialTab: 2));
    case '/guidebook':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => GuidebookScreen(
          unitId: args['unitId'],
          unitTitle: args['unitTitle'],
        ),
      );
    case '/match-madness':
      return MaterialPageRoute(builder: (_) => const MatchMadnessScreen());
    case '/league':
      return MaterialPageRoute(builder: (_) => const LeagueScreen());
    case '/radio':
      return MaterialPageRoute(builder: (_) => const RadioListScreen());
    case '/radio/episode':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => RadioPlayerScreen(episodeId: args['episodeId']),
      );
    case '/side-quests':
      return MaterialPageRoute(builder: (_) => const SideQuestListScreen());
    case '/side-quest':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => SideQuestScreen(questId: args['questId']),
      );
    case '/side-quest/result':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => SideQuestResultScreen(
          result: args['result'] as dynamic,
          quest: args['quest'] as dynamic,
          correct: (args['correct'] is num
              ? (args['correct'] as num).toInt()
              : int.tryParse(args['correct']?.toString() ?? '') ?? 0),
          total: (args['total'] is num
              ? (args['total'] as num).toInt()
              : int.tryParse(args['total']?.toString() ?? '') ?? 0),
        ),
      );
    case '/speaking':
      return MaterialPageRoute(builder: (_) => const SpeakingListScreen());
    case '/speaking/prompt':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => SpeakingPromptScreen(promptId: args['promptId']),
      );
    case '/speaking/review':
      return MaterialPageRoute(builder: (_) => const SpeakingReviewScreen());
    case '/speaking/submitted':
      return MaterialPageRoute(builder: (_) => const SpeakingSubmittedScreen());

    case '/social':
      return MaterialPageRoute(builder: (_) => const SocialHomeScreen());
    case '/social/friends':
      return MaterialPageRoute(builder: (_) => const FriendsScreen());
    case '/social/add':
      return MaterialPageRoute(builder: (_) => const AddFriendScreen());
    case '/social/requests':
      return MaterialPageRoute(builder: (_) => const RequestsScreen());
    case '/social/compare':
      return MaterialPageRoute(builder: (_) => const CompareScreen());
    case '/social/feed':
      return MaterialPageRoute(builder: (_) => const FeedScreen());
    case '/settings/language':
      return MaterialPageRoute(builder: (_) => const LanguageScreen());

    case '/chat':
      return MaterialPageRoute(builder: (_) => const ChatListScreen());
    case '/chat/thread':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      final convRaw = args['conversationId'] ?? args['chatId'];
      final convId = convRaw is num
          ? convRaw.toInt()
          : int.tryParse(convRaw?.toString() ?? '') ?? 0;
      final msgRaw = args['messageId'];
      final msgId = msgRaw is num
          ? msgRaw.toInt()
          : int.tryParse(msgRaw?.toString() ?? '') ?? 0;
      return MaterialPageRoute(
        builder: (_) => ChatThreadScreen(
          conversationId: convId,
          messageId: msgId,
        ),
      );
    case '/chat/info':
      final args = settings.arguments;
      final chatIdRaw =
          args is Map ? args['chatId'] ?? args['conversationId'] : null;
      final convId = chatIdRaw is num
          ? chatIdRaw.toInt()
          : int.tryParse(chatIdRaw?.toString() ?? '');
      if (convId == null) return null;
      return MaterialPageRoute(
        builder: (_) => ContactInfoScreen(conversationId: convId),
      );
    case '/chat/manage':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => ManageMembersScreen(
          conversationId: (args['conversationId'] is num
              ? (args['conversationId'] as num).toInt()
              : int.tryParse(args['conversationId']?.toString() ?? '') ?? 0),
        ),
      );
    case '/chat/new':
      return MaterialPageRoute(builder: (_) => const NewChatScreen());
    case '/chat/group':
      return MaterialPageRoute(builder: (_) => const CreateGroupScreen());
    case '/chat/search':
      return MaterialPageRoute(builder: (_) => const ChatSearchScreen());
    case '/chat/starred':
      return MaterialPageRoute(builder: (_) => const StarredMessagesScreen());
    case '/search':
      return MaterialPageRoute(builder: (_) => const SearchPaletteScreen());
    case '/notifications':
      return MaterialPageRoute(builder: (_) => const NotificationsScreen());
    case '/payments/purchases':
      return MaterialPageRoute(builder: (_) => const PurchasesScreen());
    case '/pro':
      return MaterialPageRoute(builder: (_) => const ProScreen());
    case '/wager':
      return MaterialPageRoute(builder: (_) => const WagerScreen());
    case '/match-leaderboard':
      return MaterialPageRoute(builder: (_) => const MatchLeaderboardScreen());
    case '/settings':
      return MaterialPageRoute(builder: (_) => const SettingsScreen());
    case '/settings/blocked':
      return MaterialPageRoute(builder: (_) => const BlockedUsersScreen());
    case '/profile/phone':
      return MaterialPageRoute(builder: (_) => const PhoneVerifyScreen());
    case '/profile/security':
      return MaterialPageRoute(builder: (_) => const Security2FAScreen());
    case '/profile/view':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      final uidRaw = args['userId'];
      final uid = uidRaw is num
          ? uidRaw.toInt()
          : int.tryParse(uidRaw?.toString() ?? '') ?? 0;
      return MaterialPageRoute(
        builder: (_) => UserProfileScreen(userId: uid),
      );
    case '/profile':
      return MaterialPageRoute(
        // ProfileScreen has no Scaffold of its own (it lives inside
        // the dashboard shell). Pushed directly - e.g. from a
        // notification - it rendered on a black background with
        // yellow "no Material" underlines and no back button.
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              Localizations.localeOf(context).languageCode == 'ar'
                  ? 'الملف الشخصي'
                  : context.t('nav.profile'),
            ),
          ),
          body: const ProfileScreen(),
        ),
      );
    case '/learn/course':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => CourseDetailScreen(
          courseId: args['courseId'].toString(),
        ),
      );
    case '/school/study-level':
      return MaterialPageRoute(
        builder: (_) => const StudyLevelSheet(),
      );
    case '/marketplace/books':
      return MaterialPageRoute(builder: (_) => const MarketplaceHomeScreen());
    case '/school/lessons/webview':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => LessonWebViewScreen(
          lessonId: args['lessonId'].toString(),
        ),
      );
    case '/school/lessons':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => school_lesson.LessonScreen(
          lessonId: args['lessonId'].toString(),
          mode: args['mode'] as String?,
          language: args['lang'] as String?,
        ),
      );
    case '/school/books':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => BookReaderScreen(
          bookId: args['bookId'].toString(),
        ),
      );
    case '/marketplace/book':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => BookDetailScreen(
          bookId: args['bookId'].toString(),
        ),
      );
    case '/library/mine':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => MyBookReaderScreen(bookId: args['bookId'].toString()),
      );
    case '/marketplace/library':
      return MaterialPageRoute(builder: (_) => const LibraryScreen());
    case '/marketplace/wishlist':
      return MaterialPageRoute(builder: (_) => const WishlistScreen());
    case '/marketplace/categories':
      return MaterialPageRoute(builder: (_) => const CategoriesScreen());
    case '/marketplace/teachers':
      return MaterialPageRoute(builder: (_) => const TeachersScreen());
    case '/marketplace/teacher':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => TeacherProfileScreen(
          teacherId: args['teacherId'].toString(),
        ),
      );
    case '/marketplace/bundles':
      return MaterialPageRoute(builder: (_) => const BundlesScreen());
    case '/marketplace/bundle':
      final args = Map<String, dynamic>.from(settings.arguments as Map? ?? {});
      return MaterialPageRoute(
        builder: (_) => BundleDetailScreen(
          bundleId: args['bundleId'].toString(),
        ),
      );
    default:
      // Unknown path (e.g. a server-supplied notification link):
      // show a friendly page instead of a blank black screen.
      return MaterialPageRoute(
        settings: effectiveSettings,
        builder: (_) => const _RouteNotFoundScreen(),
      );
  }
}
