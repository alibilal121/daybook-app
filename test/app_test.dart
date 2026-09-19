import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/auth/auth_provider.dart';
import 'package:daybook_app/models/course.dart';
import 'package:daybook_app/models/daily_goal.dart';
import 'package:daybook_app/models/exercise.dart';
import 'package:daybook_app/models/flashcard.dart';
import 'package:daybook_app/models/health_item.dart';
import 'package:daybook_app/models/leaderboard.dart';
import 'package:daybook_app/models/lesson.dart';
import 'package:daybook_app/models/matching_exercise.dart';
import 'package:daybook_app/models/progress.dart';
import 'package:daybook_app/models/task.dart';
import 'package:daybook_app/models/unit.dart';
import 'package:daybook_app/models/user.dart';
import 'package:daybook_app/models/widget.dart';
import 'package:daybook_app/models/win.dart';
import 'package:daybook_app/models/word_order_exercise.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String TEST_EMAIL = 'admin@yourdomain.com';
const String TEST_PASSWORD = 'admin123';
const String BASE_URL = 'https://realtime.erydu.com/api';

Future<ApiClient> _getApiClient() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ApiClient(prefs);
}

void main() {
  // ========================================
  // 1. TEST: API CONNECTION (SKIPPED - needs network)
  // ========================================
  group('API Connection Tests', () {
    test('Health check endpoint should return 200 (SKIPPED)', () async {
      // Network access is not available in Flutter test environment
      // Run this test manually or with integration_test
      expect(true, true);
    }, skip: 'Requires network access - run manually with integration_test');
  });

  // ========================================
  // 2. TEST: AUTHENTICATION MODELS
  // ========================================
  group('Authentication Model Tests', () {
    test('User model should parse correctly', () {
      final userJson = {
        'id': 1,
        'username': 'admin',
        'email': 'admin@yourdomain.com',
        'role': 'admin',
      };
      final user = User.fromJson(userJson);
      expect(user.id, 1);
      expect(user.username, 'admin');
      expect(user.email, 'admin@yourdomain.com');
      expect(user.role, 'admin');
    });

    test('User model should handle missing fields', () {
      final userJson = <String, dynamic>{
        'id': 1,
        'username': 'test',
        'email': 'test@example.com',
      };
      final user = User.fromJson(userJson);
      expect(user.id, 1);
      expect(user.role, 'user'); // default role
    });
  });

  // ========================================
  // 3. TEST: COURSES
  // ========================================
  group('Course Tests', () {
    test('Course model should parse correctly', () {
      final courseJson = {
        'id': 'chinese-basics',
        'language': 'Chinese',
        'name': 'Mandarin Basics',
        'description': 'Learn Mandarin Chinese',
        'icon': '🇨🇳',
        'level': 'Beginner',
      };
      final course = Course.fromJson(courseJson);
      expect(course.id, 'chinese-basics');
      expect(course.language, 'Chinese');
      expect(course.name, 'Mandarin Basics');
      expect(course.icon, '🇨🇳');
    });
  });

  // ========================================
  // 4. TEST: UNITS
  // ========================================
  group('Unit Tests', () {
    test('Unit model should parse correctly', () {
      final unitJson = {
        'id': 'chinese-unit-1',
        'course_id': 'chinese-basics',
        'title': 'Greetings & Basics',
        'description': 'Learn greetings',
        'order_number': 1,
        'vocab_count': 20,
      };
      final unit = Unit.fromJson(unitJson);
      expect(unit.id, 'chinese-unit-1');
      expect(unit.title, 'Greetings & Basics');
      expect(unit.orderNumber, 1);
    });
  });

  // ========================================
  // 5. TEST: LESSONS
  // ========================================
  group('Lesson Tests', () {
    test('Lesson model should parse correctly', () {
      final lessonJson = {
        'id': 'lesson-1-1',
        'unit_id': 'chinese-unit-1',
        'title': 'Greetings',
        'description': 'Learn greetings',
        'order_number': 1,
        'type': 'regular',
        'xp_reward': 10,
        'estimated_time': 5,
      };
      final lesson = Lesson.fromJson(lessonJson);
      expect(lesson.id, 'lesson-1-1');
      expect(lesson.title, 'Greetings');
      expect(lesson.xpReward, 10);
      expect(lesson.isCheckpoint, false);
    });
  });

  // ========================================
  // 6. TEST: EXERCISES
  // ========================================
  group('Exercise Tests', () {
    test('Exercise model should parse correctly', () {
      final exerciseJson = {
        'id': 'ex-1-1-1',
        'lesson_id': 'lesson-1-1',
        'type': 'multiple-choice',
        'question': 'How do you say Hello?',
        'options': ['你好', '再见', '谢谢', '不客气'],
        'correct_answer': '你好',
        'difficulty': 1,
        'xp_reward': 5,
      };
      final exercise = Exercise.fromJson(exerciseJson);
      expect(exercise.id, 'ex-1-1-1');
      expect(exercise.type, 'multiple-choice');
      expect(exercise.options!.length, 4);
    });
  });

  // ========================================
  // 7. TEST: PROGRESS
  // ========================================
  group('Progress Tests', () {
    test('Progress model should parse correctly', () {
      final progressJson = {
        'user_id': 1,
        'course_id': 'chinese-basics',
        'completed_lessons': ['lesson-1-1'],
        'completed_units': [],
        'total_xp': 10,
        'streak': 0,
        'longest_streak': 0,
        'hearts': 5,
      };
      final progress = LearningProgress.fromJson(progressJson);
      expect(progress.userId, 1);
      expect(progress.completedLessons.length, 1);
      expect(progress.totalXp, 10);
      expect(progress.hearts, 5);
    });
  });

  // ========================================
  // 8. TEST: TASKS
  // ========================================
  group('Task Tests', () {
    test('Task model should parse correctly', () {
      final taskJson = {
        'id': 'task_123',
        'text': 'Test task',
        'priority': 'high',
        'done': false,
        'addedDate': '2026-01-01T00:00:00.000Z',
        'carryCount': 0,
      };
      final task = Task.fromJson(taskJson);
      expect(task.id, 'task_123');
      expect(task.text, 'Test task');
      expect(task.priority, 'high');
      expect(task.done, false);
    });
  });

  // ========================================
  // 9. TEST: WINS
  // ========================================
  group('Win Tests', () {
    test('Win model should parse correctly', () {
      final winJson = {
        'id': 'win_123',
        'text': 'Test win',
        'date': '2026-01-01',
        'done': false,
      };
      final win = Win.fromJson(winJson);
      expect(win.id, 'win_123');
      expect(win.text, 'Test win');
      expect(win.done, false);
    });
  });

  // ========================================
  // 10. TEST: WIDGET MODEL
  // ========================================
  group('Widget Tests', () {
    test('Widget model should parse correctly', () {
      final widgetJson = {
        'id': 1,
        'widget_id': 'test-widget',
        'name': 'Test Widget',
        'category': 'Productivity',
        'description': 'A test widget',
        'author': 'Test Author',
        'version': '1.0.0',
        'icon': '📦',
        'status': 'approved',
        'installed_count': 10,
        'rating': 4.5,
      };
      final widget = WidgetModel.fromJson(widgetJson);
      expect(widget.name, 'Test Widget');
      expect(widget.status, 'approved');
      expect(widget.installedCount, 10);
      expect(widget.rating, 4.5);
    });
  });

  // ========================================
  // 11. TEST: MATCHING EXERCISE
  // ========================================
  group('Matching Exercise Tests', () {
    test('Matching exercise model should parse correctly', () {
      final json = {
        'id': 'match-1',
        'title': 'Match the words',
        'pairs': [
          {'leftText': 'Hello', 'rightText': '你好'},
          {'leftText': 'Goodbye', 'rightText': '再见'},
        ],
        'xpReward': 10,
      };
      final exercise = MatchingExercise.fromJson(json);
      expect(exercise.id, 'match-1');
      expect(exercise.pairs.length, 2);
      expect(exercise.pairs.first.leftText, 'Hello');
      expect(exercise.pairs.first.rightText, '你好');
    });

    test('Matching exercise should shuffle pairs', () {
      final json = {
        'id': 'match-1',
        'title': 'Match the words',
        'pairs': [
          {'leftText': 'Hello', 'rightText': '你好'},
          {'leftText': 'Goodbye', 'rightText': '再见'},
          {'leftText': 'Thank you', 'rightText': '谢谢'},
        ],
        'xpReward': 10,
      };
      final exercise = MatchingExercise.fromJson(json);
      final shuffled = exercise.shuffledPairs;
      expect(shuffled.length, exercise.pairs.length);
    });
  });

  // ========================================
  // 12. TEST: FLASHCARD
  // ========================================
  group('Flashcard Tests', () {
    test('Flashcard model should parse correctly', () {
      final json = {
        'id': 'set-1',
        'title': 'Chinese Basics',
        'cards': [
          {'front': 'Hello', 'back': '你好'},
          {'front': 'Goodbye', 'back': '再见'},
        ],
        'xpReward': 20,
      };
      final set = FlashcardSet.fromJson(json);
      expect(set.id, 'set-1');
      expect(set.cards.length, 2);
      expect(set.cards.first.front, 'Hello');
      expect(set.cards.first.back, '你好');
    });
  });

  // ========================================
  // 13. TEST: WORD ORDER EXERCISE
  // ========================================
  group('Word Order Exercise Tests', () {
    test('Word order exercise should shuffle words', () {
      final json = {
        'id': 'word-1',
        'title': 'Arrange the sentence',
        'correctSentence': 'Hello my name is John',
        'xpReward': 15,
      };
      final exercise = WordOrderExercise.fromJson(json);
      expect(exercise.correctSentence, 'Hello my name is John');
      expect(exercise.shuffledWords.length, 5);
    });
  });

  // ========================================
  // 14. TEST: LEADERBOARD
  // ========================================
  group('Leaderboard Tests', () {
    test('Leaderboard model should parse correctly', () {
      final json = {
        'id': 'weekly-1',
        'title': 'Weekly Leaderboard',
        'entries': [
          {'rank': 1, 'username': 'User1', 'totalXp': 500, 'streak': 7},
          {'rank': 2, 'username': 'User2', 'totalXp': 400, 'streak': 5},
        ],
        'userRank': 2,
      };
      final leaderboard = Leaderboard.fromJson(json);
      expect(leaderboard.entries.length, 2);
      expect(leaderboard.userRank, 2);
      expect(leaderboard.entries.first.totalXp, 500);
    });
  });

  // ========================================
  // 15. TEST: DAILY GOAL
  // ========================================
  group('Daily Goal Tests', () {
    test('Daily goal model should parse correctly', () {
      final json = {
        'targetXp': 50,
        'targetLessons': 3,
        'currentXp': 20,
        'currentLessons': 1,
        'isComplete': false,
      };
      final goal = DailyGoal.fromJson(json);
      expect(goal.targetXp, 50);
      expect(goal.targetLessons, 3);
      expect(goal.currentXp, 20);
      expect(goal.xpProgress, 0.4);
      expect(goal.lessonProgress, 1 / 3);
    });
  });

  // ========================================
  // 16. TEST: AUTH PROVIDER
  // ========================================
  group('Auth Provider Tests', () {
    test('AuthProvider should initialize with no user', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = ApiClient(prefs);
      final provider = AuthProvider(api, prefs);
      expect(provider.isAuthenticated, false);
      expect(provider.user, null);
    });
  });

  // ========================================
  // 17. TEST: API CLIENT
  // ========================================
  group('ApiClient Tests', () {
    test('ApiClient should be created with correct base URL', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = ApiClient(prefs);
      expect(api.dio.options.baseUrl, BASE_URL);
    });
  });

  // ========================================
  // 18. TEST: HEALTH ITEM
  // ========================================
  group('Health Item Tests', () {
    test('Health item model should parse correctly', () {
      final json = {
        'id': 'h1',
        'label': 'Magnesium (AM)',
        'time': '08:00',
        'checked': false,
        'isExample': true,
      };
      final item = HealthItem.fromJson(json);
      expect(item.id, 'h1');
      expect(item.label, 'Magnesium (AM)');
      expect(item.time, '08:00');
      expect(item.checked, false);
      expect(item.isExample, true);
    });
  });
}
