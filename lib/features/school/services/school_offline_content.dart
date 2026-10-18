import 'dart:convert';

/// Keep legacy questions alongside authored blocks/layout in the same pack.
/// Older downloads remain readable without this optional metadata.
String packSchoolOfflineContent(Map<String, dynamic> lesson,
    [Map<String, String> replacements = const {}]) {
  final raw = lesson['content_json_published'] ?? lesson['content_json'];
  final decoded = raw is String && raw.isNotEmpty ? jsonDecode(raw) : raw;
  final content =
      decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  content['_offlineLesson'] = {
    'items': lesson['items'] ?? [],
    'summary':
        lesson['summary'] ?? lesson['summary_ar'] ?? lesson['summary_en'],
  };
  dynamic rewrite(dynamic node) {
    if (node is Map) return node.map((k, v) => MapEntry(k, rewrite(v)));
    if (node is List) return node.map(rewrite).toList();
    if (node is String) {
      for (final entry in replacements.entries) {
        node = node.replaceAll(entry.key, entry.value);
      }
    }
    return node;
  }

  return jsonEncode(rewrite(content));
}

/// Media in block fields, legacy questions, embedded HTML and CSS must all
/// be included. Hyperlinks and data/inline SVG content are not downloads.
Set<String> schoolOfflineMediaUrls(dynamic node) {
  final urls = <String>{};
  final extension = RegExp(
      r'\.(?:png|jpe?g|gif|webp|svg|mp3|wav|m4a|ogg|aac|mp4|webm|mov|m3u8|mkv)(?:[?#].*)?$',
      caseSensitive: false);
  void add(String raw) {
    final value = raw.trim().replaceAll('&amp;', '&');
    if (value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('/uploads/') ||
        value.startsWith('/media/')) {
      urls.add(value);
    }
  }

  void walk(dynamic value, [String key = '']) {
    if (value is Map) {
      for (final e in value.entries) {
        walk(e.value, e.key.toString());
      }
    } else if (value is List) {
      for (final entry in value) {
        walk(entry, key);
      }
    } else if (value is String) {
      if (extension.hasMatch(value.trim()) ||
          RegExp(r'(url|src|image|poster|audio|video)', caseSensitive: false)
              .hasMatch(key)) {
        add(value);
      }
      for (final match in RegExp(r'''(?:src|poster)\s*=\s*["']([^"']+)["']''',
              caseSensitive: false)
          .allMatches(value)) {
        add(match.group(1)!);
      }
      for (final match in RegExp(r'''url\(\s*["']?([^\s)"']+)["']?\s*\)''',
              caseSensitive: false)
          .allMatches(value)) {
        add(match.group(1)!);
      }
    }
  }

  walk(node);
  return urls;
}

String stableSchoolMediaHash(String value) {
  final mask = BigInt.parse('ffffffffffffffff', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  var hash = BigInt.parse('cbf29ce484222325', radix: 16);
  for (final byte in utf8.encode(value)) {
    hash = ((hash ^ BigInt.from(byte)) * prime) & mask;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}
