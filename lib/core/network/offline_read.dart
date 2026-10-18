import 'dart:async';
import '../api/api_exception.dart';

bool isOfflineReadFailure(Object error) =>
    error is TimeoutException ||
    (error is ApiException &&
        (error.statusCode == null || error.statusCode! >= 500));

/// Known offline + usable local data never waits for a request timeout.
/// With no local data, still attempt the API: reachability can be stale.
/// HTTP denials and invalid payloads never silently become cached successes.
Future<T> readWithOfflineFallback<T>({
  required bool preferCache,
  required Future<T?> Function() readCached,
  required Future<T> Function() fetchLive,
}) async {
  Future<T?> cached() async {
    try {
      return await readCached();
    } catch (_) {
      return null;
    }
  }

  if (preferCache) {
    final value = await cached();
    if (value != null) return value;
  }
  try {
    return await fetchLive().timeout(const Duration(seconds: 8));
  } catch (error) {
    if (!isOfflineReadFailure(error)) rethrow;
    final value = await cached();
    if (value != null) return value;
    rethrow;
  }
}
