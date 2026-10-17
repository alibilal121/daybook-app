import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/providers/prefs_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'returning user retains completed onboarding and account switching reloads it',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    final users = <bool>[true, false];
    api.dio.interceptors.add(InterceptorsWrapper(onRequest: (req, handler) {
      if (req.path != '/user/prefs') {
        return handler.reject(DioException(requestOptions: req));
      }
      handler.resolve(Response(requestOptions: req, statusCode: 200, data: {
        'onboardingComplete': users.removeAt(0),
        'dailyGoalMinutes': 10,
      }));
    }));
    final provider = PrefsProvider(api);
    await provider.load(userId: 1);
    expect(provider.loadedForAccount(1), true);
    expect(provider.needsOnboarding, false);
    provider.resetForAccount(null); // Sign out
    expect(provider.loaded, false);
    expect(provider.loadedForAccount(1), false);
    await provider.load(userId: 2); // New account is not yet onboarded
    expect(provider.loadedForAccount(2), true);
    expect(provider.needsOnboarding, true);
  });
}
