import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/db/db.dart';
import 'clip_models.dart';
import 'clips_api.dart';
import 'hear_it_panel.dart';

/// Hear it — search a word or phrase and watch real people say it.
/// Mirrors React pages/learning/HearIt.jsx.
class HearItScreen extends StatefulWidget {
  const HearItScreen({super.key, this.initialQuery, this.initialLang});
  final String? initialQuery;
  final String? initialLang;

  @override
  State<HearItScreen> createState() => _HearItScreenState();
}

class _HearItScreenState extends State<HearItScreen> {
  late final TextEditingController _text = TextEditingController(text: widget.initialQuery ?? '');
  late String _lang = toLangCode(widget.initialLang ?? context.read<LearningProvider>().learningLang);
  late String _query = widget.initialQuery ?? '';
  List<String> _langs = [];

  String _tr(String key, String fallback) {
    final v = context.t(key);
    return v == key ? fallback : v;
  }

  @override
  void initState() {
    super.initState();
    ClipsApi(context.read<ApiClient>()).languages().then((l) {
      if (mounted) setState(() => _langs = l);
    }).catchError((Object _) {});
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() => _query = _text.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final langs = {if (_lang.isNotEmpty) _lang, ..._langs}.toList();
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(_tr('hearIt.title', 'Hear it'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DbSpace.x4),
          children: [
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _submit(),
                  maxLength: 100,
                  textDirection: rtlLangs.contains(_lang) ? TextDirection.rtl : null,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: _tr('hearIt.placeholder', 'Type a word or phrase…'),
                    prefixIcon: const Icon(LucideIcons.search),
                    suffixIcon: IconButton(icon: const Icon(LucideIcons.arrowRight), onPressed: _submit, tooltip: _tr('hearIt.search', 'Search')),
                    border: OutlineInputBorder(borderRadius: DbRadius.rXl),
                  ),
                ),
              ),
              if (langs.length > 1) ...[
                const SizedBox(width: DbSpace.x2),
                DropdownButton<String>(
                  value: _lang.isEmpty ? null : _lang,
                  hint: Text(_tr('hearIt.language', 'Language')),
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final l in langs) DropdownMenuItem(value: l, child: Text(languageNames[l] ?? l)),
                  ],
                  onChanged: (v) => setState(() => _lang = v ?? _lang),
                ),
              ],
            ]),
            const SizedBox(height: DbSpace.x4),
            if (_query.isEmpty)
              DbEmptyState(
                icon: LucideIcons.ear,
                title: _tr('hearIt.title', 'Hear it'),
                body: _tr('hearIt.intro', 'Hear how real people say any word or phrase — in real sentences, at natural speed.'),
              )
            else
              HearItPanel(key: ValueKey('$_query|$_lang'), query: _query, lang: _lang),
          ],
        ),
      ),
    );
  }
}
