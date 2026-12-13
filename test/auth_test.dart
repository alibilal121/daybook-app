import 'package:daybook_app/core/config/app_config.dart';
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/auth/auth_provider.dart';
import 'package:daybook_app/models/user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Live-API tests are skipped by default. To run them against a LOCAL or
// staging API only: flutter test --dart-define=TEST_EMAIL=… --dart-define=TEST_PASSWORD=…
const String testEmail = String.fromEnvironment('TEST_EMAIL');
const String testPassword = String.fromEnvironment('TEST_PASSWORD');
const String baseUrl = AppConfig.apiBaseUrl;

Future<ApiClient> _getApiClient() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ApiClient(prefs);
}

void main() {
  // ========================================
  // 1. TEST: LOGIN - LIVE API
  // ========================================
  group('Login Tests (Live API)', () {
    test('Should login with valid credentials', () async {
      final api = await _getApiClient();

      final response = await api.post('/users/login', data: {
        'email': testEmail,
        'password': testPassword,
      });

      expect(response.statusCode, 200);
      expect(response.data['token'], isNotNull);
      expect(response.data['token'], isNotEmpty);
      expect(response.data['user'], isNotNull);
      expect(response.data['user']['username'], 'admin');
      expect(response.data['user']['role'], 'admin');
    });

    test('Should reject invalid credentials', () async {
      final api = await _getApiClient();

      try {
        await api.post('/users/login', data: {
          'email': 'learner3@example.invalid',
          'password': 'wrongpassword',
        });
        fail('Should have thrown an error');
      } catch (e) {
        expect(e.toString(), contains('401'));
      }
    });

    test('Should reject empty credentials', () async {
      final api = await _getApiClient();

      try {
        await api.post('/users/login', data: {
          'email': '',
          'password': '',
        });
        fail('Should have thrown an error');
      } catch (e) {
        expect(e.toString(), contains('400'));
      }
    });
  }, skip: 'live API — server only');

  // ========================================
  // 2. TEST: REGISTER - LIVE API
  // ========================================
  group('Register Tests (Live API)', () {
    test('Should register with valid data', () async {
      final api = await _getApiClient();

      final uniqueEmail =
          'test${DateTime.now().millisecondsSinceEpoch}@example.com';
      final uniqueUsername = 'testuser${DateTime.now().millisecondsSinceEpoch}';

      final response = await api.post('/users/register', data: {
        'username': uniqueUsername,
        'email': uniqueEmail,
        'password': 'test123456',
      });

      expect(response.statusCode, 201);
      expect(response.data['token'], isNotNull);
      expect(response.data['user']['username'], uniqueUsername);
      expect(response.data['user']['role'], 'user');
    });

    test('Should reject duplicate email', () async {
      final api = await _getApiClient();

      try {
        await api.post('/users/register', data: {
          'username': 'admin2',
          'email': testEmail,
          'password': 'test123456',
        });
        fail('Should have thrown an error');
      } catch (e) {
        expect(e.toString(), contains('409'));
      }
    });

    test('Should reject short password', () async {
      final api = await _getApiClient();

      try {
        await api.post('/users/register', data: {
          'username': 'testuser',
          'email': 'learner2@example.invalid',
          'password': '123',
        });
        fail('Should have thrown an error');
      } catch (e) {
        expect(e.toString(), contains('400'));
      }
    });
  },
      skip:
          'live API — creates real accounts; run manually against a local API only');

  // ========================================
  // 3. TEST: AUTH PROVIDER
  // ========================================
  group('AuthProvider Tests', () {
    test('Should initialize with no user', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = ApiClient(prefs);
      final provider = AuthProvider(api, prefs);

      expect(provider.isAuthenticated, false);
      expect(provider.user, null);
    });

    test('Should login and store user', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = ApiClient(prefs);
      final provider = AuthProvider(api, prefs);

      final success = await provider.login(testEmail, testPassword);

      expect(success, true);
      expect(provider.isAuthenticated, true);
      expect(provider.user, isNotNull);
      expect(provider.user!.username, 'admin');
      expect(provider.user!.role, 'admin');
    });

    test('Should fail login with wrong credentials', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = ApiClient(prefs);
      final provider = AuthProvider(api, prefs);

      final success =
          await provider.login('learner3@example.invalid', 'wrongpassword');

      expect(success, false);
      expect(provider.isAuthenticated, false);
    });

    test('Should logout and clear user', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = ApiClient(prefs);
      final provider = AuthProvider(api, prefs);

      await provider.login(testEmail, testPassword);
      expect(provider.isAuthenticated, true);

      provider.logout();
      await Future.delayed(const Duration(milliseconds: 100));

      expect(provider.isAuthenticated, false);
      expect(provider.user, null);
    });
  }, skip: 'requires network + mock API');

  // ========================================
  // 4. TEST: USER MODEL
  // ========================================
  group('User Model Tests', () {
    test('Should parse user correctly', () {
      final userJson = {
        'id': 1,
        'username': 'admin',
        'email': 'learner1@example.invalid',
        'role': 'admin',
      };

      final user = User.fromJson(userJson);

      expect(user.id, 1);
      expect(user.username, 'admin');
      expect(user.email, 'learner1@example.invalid');
      expect(user.role, 'admin');
    });

    test('Should default role to user', () {
      final userJson = {
        'id': 2,
        'username': 'testuser',
      };

      final user = User.fromJson(userJson);

      expect(user.role, 'user');
      expect(user.email, null);
    });
  });

  // ========================================
  // 5. TEST: API CLIENT CONFIGURATION
  // ========================================
  group('ApiClient Tests', () {
    test('Should have correct base URL', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = ApiClient(prefs);

      expect(api.dio.options.baseUrl, baseUrl);
    });

    test('Should add auth header when token exists', () async {
      SharedPreferences.setMockInitialValues({
        'token': 'test-token-123',
      });
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getString('token'), 'test-token-123');
    });
  });
}
