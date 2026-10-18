import 'package:daybook_app/core/navigation/route_aliases.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('React learning and gamification routes retain Flutter equivalents', () {
    expect(
        canonicalizeRouteSettings(
                const RouteSettings(name: '/gamification/leaderboard'))
            .name,
        '/league');
    expect(
        canonicalizeRouteSettings(
                const RouteSettings(name: '/practice/speaking'))
            .name,
        '/speaking');
  });

  test('route arguments survive alias translation', () {
    const args = {'lesson': 'abc'};
    final route = canonicalizeRouteSettings(
        const RouteSettings(name: '/welcome', arguments: args));
    expect(route.name, '/onboarding');
    expect(route.arguments, same(args));
  });

  test('unknown routes are passed through unchanged', () {
    const original = RouteSettings(name: '/school/lessons/example');
    expect(canonicalizeRouteSettings(original), same(original));
  });
}
