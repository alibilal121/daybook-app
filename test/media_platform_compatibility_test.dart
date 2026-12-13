import 'package:daybook_app/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/core/config/learning_media_file_cache.dart';
import 'package:daybook_app/core/config/stable_media_hash.dart';

void main() {
  test('media hash preserves signed 64-bit legacy file names', () {
    expect(stableMediaHash(''), '-340d631b7bdddcdb');
    expect(stableMediaHash('a'), '-509c23b379fe1374');
    expect(stableMediaHash('hello'), '-5bcf27b97f5542f5');
  });
  test('media URL allowlist excludes unrelated or credentialed origins', () {
    expect(
        LearningMediaFileCache.isAllowedUrl(
            '${AppConfig.websiteOrigin}/story-covers/example.svg?v=1'),
        isTrue);
    for (final url in [
      'https://example.invalid/story-covers/example.svg',
      'http://example.invalid/story-covers/example.svg',
      'https://example.invalid:444/story-covers/example.svg',
      'https://name@example.invalid/story-covers/example.svg',
      '${AppConfig.websiteOrigin}/private/example.svg',
    ]) {
      expect(LearningMediaFileCache.isAllowedUrl(url), isFalse);
    }
  });
}
