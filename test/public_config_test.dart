import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/core/config/app_config.dart';
import 'package:daybook_app/firebase_options.dart';

void main() {
  test('independent build defaults to local services', () {
    expect(AppConfig.apiOrigin, 'http://127.0.0.1:3000');
    expect(AppConfig.websiteOrigin, 'http://127.0.0.1:5173');
    expect(AppConfig.apiBaseUrl, 'http://127.0.0.1:3000/api');
    expect(AppConfig.resolveAssetUrl('/story-covers/example.svg'),
        'http://127.0.0.1:5173/story-covers/example.svg');
  });
  test('push is disabled without explicit independent configuration', () {
    expect(DefaultFirebaseOptions.configured, isFalse);
    expect(() => DefaultFirebaseOptions.currentPlatform, throwsStateError);
  });
}
