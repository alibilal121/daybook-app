import '../../core/i18n/l10n.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';

Map<String, dynamic>? _supportCache;

/// Support info from the server (cached). Null when it cannot be loaded.
Future<Map<String, dynamic>?> loadSupportInfo(BuildContext context,
    {bool refresh = false}) async {
  if (_supportCache != null && !refresh) return _supportCache;
  try {
    final r = await context.read<ApiClient>().get('/support/info');
    if (r.data is Map) _supportCache = Map<String, dynamic>.from(r.data as Map);
  } catch (e) {
    debugPrint('Support info: $e');
  }
  return _supportCache;
}

/// Opens the support sheet: chat with the Erydu team (the normal chat), WhatsApp, email.
/// Used by the floating button and the "Support" item in the side menu.
Future<void> showSupportSheet(BuildContext context) async {
  final info = await loadSupportInfo(context);
  if (!context.mounted || info == null) return;
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  final hours = ar
      ? (info['hours_ar'] ?? info['hours_en'])?.toString()
      : (info['hours_en'] ?? info['hours_ar'])?.toString();

  Future<void> startChat(BuildContext sheetContext) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final api = context.read<ApiClient>();
    final failed = ar
        ? 'تعذّر فتح الدردشة. حاول مرة أخرى.'
        : 'Could not open the chat. Please try again.';
    try {
      final r =
          await api.post('/support/open', data: {'lang': ar ? 'ar' : 'en'});
      final id = (r.data['conversation_id'] as num).toInt();
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
      nav.pushNamed('/chat/thread', arguments: {'conversationId': id});
    } catch (e) {
      debugPrint('Support open: $e');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ar ? 'تحتاج مساعدة؟' : context.t('ui.need_help'),
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text(ar ? 'تحدث مع فريق إيريدو.' : context.t('ui.talk_to_the_erydu_team')),
            const SizedBox(height: 14),
            if (info['bot_enabled'] == true)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    showAssistantDialog(context, info);
                  },
                  icon: const Icon(LucideIcons.bot),
                  label: Text(ar ? 'اسأل المساعد' : context.t('ui.ask_the_assistant')),
                ),
              ),
            if (info['chat_enabled'] == true)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => startChat(sheetContext),
                    icon: const Icon(LucideIcons.messageCircle),
                    label: Text(ar ? 'الدردشة مع الدعم' : context.t('ui.chat_with_support')),
                  ),
                ),
              ),
            if ((info['whatsapp_number']?.toString() ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade600),
                    onPressed: () => launchUrl(
                        Uri.parse('https://wa.me/${info['whatsapp_number']}'),
                        mode: LaunchMode.externalApplication),
                    icon: const Icon(LucideIcons.messageCircle),
                    label: Text(ar ? 'واتساب' : 'WhatsApp'),
                  ),
                ),
              ),
            if ((info['email']?.toString() ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        launchUrl(Uri.parse('mailto:${info['email']}')),
                    icon: const Icon(LucideIcons.mail),
                    label: Text(ar ? 'راسلنا بالبريد' : context.t('ui.email_us')),
                  ),
                ),
              ),
            if (hours != null && hours.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('${ar ? 'أوقات العمل' : 'Hours'}: $hours',
                    style: const TextStyle(fontSize: 12)),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showAssistantDialog(
    BuildContext context, Map<String, dynamic> info) async {
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  final api = context.read<ApiClient>();
  final input = TextEditingController();
  final messages = <Map<String, String>>[
    {
      'role': 'assistant',
      'content': ar ? 'مرحبًا! كيف أساعدك؟' : 'Hello! How can I help you?'
    },
  ];
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Row(children: [
          const Icon(LucideIcons.bot),
          const SizedBox(width: 8),
          Expanded(
              child: Text((info['bot_name'] ?? 'Erydu Assistant').toString()))
        ]),
        content: SizedBox(
          width: 420,
          height: 360,
          child: Column(children: [
            Expanded(
                child: ListView.builder(
                    itemCount: messages.length,
                    itemBuilder: (_, i) {
                      final m = messages[i];
                      return Align(
                          alignment: m['role'] == 'user'
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                          child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: m['role'] == 'user'
                                      ? Theme.of(context)
                                          .colorScheme
                                          .primaryContainer
                                      : Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(14)),
                              child: Text(m['content'] ?? '')));
                    })),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) async {
                        final text = input.text.trim();
                        if (text.isEmpty) return;
                        input.clear();
                        setState(() =>
                            messages.add({'role': 'user', 'content': text}));
                        try {
                          final r = await api.post('/support/ask', data: {
                            'message': text,
                            'lang': ar ? 'ar' : 'en',
                            'history': messages
                          });
                          setState(() => messages.add({
                                'role': 'assistant',
                                'content': (r.data['answer'] ?? '').toString()
                              }));
                        } catch (_) {
                          setState(() => messages.add({
                                'role': 'assistant',
                                'content': ar
                                    ? 'تعذّر الرد الآن.'
                                    : 'I could not answer right now.'
                              }));
                        }
                      },
                      decoration: InputDecoration(
                          hintText:
                              ar ? 'اكتب سؤالك...' : context.t('ui.type_your_question')))),
              IconButton(
                  icon: const Icon(LucideIcons.send),
                  onPressed: () async {
                    final text = input.text.trim();
                    if (text.isEmpty) return;
                    input.clear();
                    setState(
                        () => messages.add({'role': 'user', 'content': text}));
                    try {
                      final r = await api.post('/support/ask', data: {
                        'message': text,
                        'lang': ar ? 'ar' : 'en',
                        'history': messages
                      });
                      setState(() => messages.add({
                            'role': 'assistant',
                            'content': (r.data['answer'] ?? '').toString()
                          }));
                    } catch (_) {
                      setState(() => messages.add({
                            'role': 'assistant',
                            'content': ar
                                ? 'تعذّر الرد الآن.'
                                : 'I could not answer right now.'
                          }));
                    }
                  })
            ])
          ]),
        ),
      ),
    ),
  );
  input.dispose();
}

/// Floating support button. Hidden until the owner turns Support on in the admin panel.
class SupportFab extends StatefulWidget {
  const SupportFab({super.key});
  @override
  State<SupportFab> createState() => _SupportFabState();
}

class _SupportFabState extends State<SupportFab> {
  Map<String, dynamic>? _info = _supportCache;

  @override
  void initState() {
    super.initState();
    if (_info == null) {
      loadSupportInfo(context).then((v) {
        if (mounted) setState(() => _info = v);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_info == null || _info!['enabled'] != true) {
      return const SizedBox.shrink();
    }
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return FloatingActionButton.small(
      heroTag: 'support-fab',
      tooltip: ar ? 'الدعم' : context.t('ui.support'),
      onPressed: () => showSupportSheet(context),
      child: const Icon(LucideIcons.headset),
    );
  }
}
