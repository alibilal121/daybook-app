from pathlib import Path
r=Path('/Users/ali/Projects/daybook_app')
p=r/'lib/screens/learning/exercise_screen.dart';s=p.read_text()
s=s.replace("      for (final raw in lang['variants'] as List) {\n        final voice = raw as Map<String, dynamic>;\n        final base = voice['base_url']?.toString() ?? '';","""      final bases = [
        for (final raw in lang['variants'] as List)
          (raw as Map)['base_url']?.toString() ?? '',
        ...((lang['source_base_urls'] as List?) ?? []).map((v) => v.toString()),
      ];
      for (final base in bases) {
        final uri = Uri.tryParse(base);
        if (uri?.scheme != 'https' || uri?.host != 'realtime.erydu.com' ||
            !(uri?.path.startsWith('/media/audio/') ?? false) || !base.endsWith('/')) continue;""")
s=s.replace("    final pack = _voiceForUrl(source);","""    Map<String, dynamic>? pack = _voiceForUrl(source);
    if (pack == null) {
      final locale = ex.metadata['lang']?.toString();
      for (final language in _voiceLanguages) {
        if (language['locale'] == locale) {
          pack = {'locale': locale, 'voices': (language['variants'] as List).cast<Map<String, dynamic>>(), 'default': language['default_variant']};
          break;
        }
      }
    }""")
p.write_text(s)
p=r/'lib/screens/learning/guidebook_screen.dart';s=p.read_text()
s=s.replace("        if (title.isNotEmpty) ...[","""        if (_text(data['image_url']).startsWith('https://realtime.erydu.com/media/learning/')) ...[
          Center(child: Image.network(_text(data['image_url']), width: 112, height: 112,
            fit: BoxFit.contain, semanticLabel: _text(data['image_alt']),
            errorBuilder: (_, __, ___) => const SizedBox.shrink())),
          const SizedBox(height: DbSpace.x3),
        ],
        if (title.isNotEmpty) ...[""")
p.write_text(s)
print('Updated native voice sources and guidebook pictures')
