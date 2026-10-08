import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/media/media_url.dart';
import '../../widgets/db/db.dart';
import '../../widgets/support/support_fab.dart';

/// Support screen, same content as the website: logo, ways to reach us, AI helper, common questions.
/// Everything shown here is controlled from the admin panel (Support settings).
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _Msg {
  _Msg(this.role, this.content);
  final String role;
  final String content;
}

class _SupportScreenState extends State<SupportScreen> {
  Map<String, dynamic>? _info;
  bool _loading = true;
  bool _opening = false;
  bool _asking = false;
  int _openFaq = -1;
  final _msgs = <_Msg>[];
  final _text = TextEditingController();
  final _scroll = ScrollController();

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final info = await loadSupportInfo(context, refresh: true);
      if (mounted) setState(() { _info = info; _loading = false; });
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String? _s(String k) {
    final v = _info?[k]?.toString() ?? '';
    return v.isEmpty ? null : v;
  }

  String? _pick(String en, String ar) => _ar ? (_s(ar) ?? _s(en)) : (_s(en) ?? _s(ar));

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Could not open it.', 'تعذّر فتحه.'))));
    }
  }

  Future<void> _startChat() async {
    if (_opening) return;
    setState(() => _opening = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failed = _t('Could not open the chat. Please try again.', 'تعذّر فتح الدردشة. حاول مرة أخرى.');
    try {
      final r = await context.read<ApiClient>().post('/support/open', data: {'lang': _ar ? 'ar' : 'en'});
      final id = (r.data['conversation_id'] as num).toInt();
      nav.pushNamed('/chat/thread', arguments: {'conversationId': id});
    } catch (e) {
      debugPrint('Support open: $e');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _ask() async {
    final q = _text.text.trim();
    if (q.isEmpty || _asking) return;
    final history = [for (final m in _msgs) {'role': m.role, 'content': m.content}];
    final busy = _t('The assistant is busy. Please try again or chat with our team.', 'المساعد مشغول. حاول مرة أخرى أو تحدث مع فريقنا.');
    final api = context.read<ApiClient>();
    setState(() { _msgs.add(_Msg('user', q)); _text.clear(); _asking = true; });
    _toEnd();
    try {
      final r = await api.post('/support/ask', data: {'message': q, 'history': history, 'lang': _ar ? 'ar' : 'en'});
      final a = (r.data is Map ? r.data['answer'] : null)?.toString() ?? busy;
      if (mounted) setState(() => _msgs.add(_Msg('assistant', a)));
    } catch (e) {
      if (mounted) setState(() => _msgs.add(_Msg('assistant', busy)));
    } finally {
      if (mounted) setState(() => _asking = false);
      _toEnd();
    }
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });

  Widget _header(DbColors c) {
    final logo = resolveMediaUrl(_s('logo_url'));
    final tagline = _pick('tagline_en', 'tagline_ar');
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: logo != null
            ? Image.network(logo, width: 80, height: 80, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _appIcon())
            : _appIcon(),
      ),
      const SizedBox(height: 12),
      Text('${_s('app_name') ?? 'Erydu'} · ${_t('Support', 'الدعم')}', textAlign: TextAlign.center, style: DbType.heading.copyWith(color: c.text)),
      if (tagline != null) ...[
        const SizedBox(height: 4),
        Text(tagline, textAlign: TextAlign.center, style: DbType.body.copyWith(color: c.textMuted)),
      ],
    ]);
  }

  Widget _appIcon() => Image.asset('assets/branding/png/app_icon_1024.png', width: 80, height: 80, fit: BoxFit.cover);

  Widget _row(DbColors c, IconData icon, String label, {String? sub, VoidCallback? onTap, bool busy = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DbCard(
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: c.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: busy
                ? const Padding(padding: EdgeInsets.all(11), child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(icon, size: 18, color: c.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: DbType.titleLg.copyWith(color: c.text, fontSize: 15)),
              if (sub != null) Text(sub, style: DbType.caption.copyWith(color: c.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _label(DbColors c, String text) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(text.toUpperCase(), style: DbType.label.copyWith(color: c.textMuted)),
      );

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final info = _info;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(_t('Support', 'الدعم')), backgroundColor: c.bg, elevation: 0),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : info == null || info['enabled'] != true
              ? Center(child: Text(_t('Support is not available right now.', 'الدعم غير متاح الآن.'), style: DbType.body.copyWith(color: c.textMuted)))
              : ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    _header(c),
                    _label(c, _t('Contact us', 'تواصل معنا')),
                    if (info['chat_enabled'] == true)
                      _row(c, LucideIcons.messageCircle, _t('Chat with our team', 'الدردشة مع الفريق'),
                          sub: _t('A person replies in the app', 'يرد عليك شخص داخل التطبيق'), onTap: _startChat, busy: _opening),
                    if (_s('whatsapp_number') != null)
                      _row(c, LucideIcons.messageCircle, _t('WhatsApp', 'واتساب'), sub: '+${_s('whatsapp_number')}',
                          onTap: () => _open('https://wa.me/${_s('whatsapp_number')}')),
                    if (_s('phone') != null)
                      _row(c, LucideIcons.phone, _t('Call us', 'اتصل بنا'), sub: _s('phone'),
                          onTap: () => _open('tel:${_s('phone')!.replaceAll(RegExp(r'[^\d+]'), '')}')),
                    if (_s('email') != null)
                      _row(c, LucideIcons.mail, _t('Email', 'البريد الإلكتروني'), sub: _s('email'), onTap: () => _open('mailto:${_s('email')}')),
                    if (_s('telegram_url') != null) _row(c, LucideIcons.send, _t('Telegram', 'تيليغرام'), onTap: () => _open(_s('telegram_url')!)),
                    if (_s('instagram_url') != null) _row(c, LucideIcons.instagram, _t('Instagram', 'إنستغرام'), onTap: () => _open(_s('instagram_url')!)),
                    if (_s('facebook_url') != null) _row(c, LucideIcons.facebook, _t('Facebook', 'فيسبوك'), onTap: () => _open(_s('facebook_url')!)),
                    if (_s('website_url') != null)
                      _row(c, LucideIcons.globe, _t('Website', 'الموقع'), sub: _s('website_url')!.replaceFirst(RegExp(r'^https?://'), ''),
                          onTap: () => _open(_s('website_url')!)),
                    if (_pick('address_en', 'address_ar') != null) _row(c, LucideIcons.mapPin, _t('Address', 'العنوان'), sub: _pick('address_en', 'address_ar')),
                    if (_pick('hours_en', 'hours_ar') != null) _row(c, LucideIcons.clock, _t('Working hours', 'أوقات العمل'), sub: _pick('hours_en', 'hours_ar')),
                    if (info['bot_enabled'] == true) ..._assistant(c),
                    if (info['faq'] is List && (info['faq'] as List).isNotEmpty) ..._faq(c, info['faq'] as List),
                  ],
                ),
    );
  }

  List<Widget> _assistant(DbColors c) {
    Widget bubble(String text, bool mine) => Align(
          alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(color: mine ? c.primary : c.surface, borderRadius: BorderRadius.circular(16), border: mine ? null : Border.all(color: c.border)),
            child: Text(text, style: DbType.body.copyWith(color: mine ? Colors.white : c.text)),
          ),
        );
    return [
      _label(c, _t('Ask the assistant', 'اسأل المساعد')),
      DbCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(LucideIcons.bot, size: 14, color: c.textMuted),
            const SizedBox(width: 6),
            Expanded(child: Text('${_s('bot_name') ?? 'Assistant'} · ${_t('Quick answers, any time. For anything else, chat with our team.', 'إجابات سريعة في أي وقت. لأي أمر آخر تحدث مع فريقنا.')}',
                style: DbType.caption.copyWith(color: c.textMuted))),
          ]),
          const SizedBox(height: 10),
          bubble(_t('Hi! How can I help you?', 'مرحبًا! كيف أساعدك؟'), false),
          for (final m in _msgs) bubble(m.content, m.role == 'user'),
          if (_asking) const Padding(padding: EdgeInsets.all(6), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _text,
                maxLength: 500,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _ask(),
                decoration: InputDecoration(counterText: '', hintText: _t('Type your question…', 'اكتب سؤالك…'), isDense: true, border: const OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _asking ? null : _ask, icon: const Icon(LucideIcons.send, size: 18), tooltip: _t('Send', 'إرسال')),
          ]),
        ]),
      ),
    ];
  }

  List<Widget> _faq(DbColors c, List faq) {
    return [
      _label(c, _t('Common questions', 'أسئلة شائعة')),
      for (var i = 0; i < faq.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: DbCard(
            onTap: () => setState(() => _openFaq = _openFaq == i ? -1 : i),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(_faqText(faq[i], 'q'), style: DbType.titleLg.copyWith(color: c.text, fontSize: 15))),
                Icon(_openFaq == i ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 16, color: c.textMuted),
              ]),
              if (_openFaq == i) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_faqText(faq[i], 'a'), style: DbType.body.copyWith(color: c.textMuted))),
            ]),
          ),
        ),
    ];
  }

  String _faqText(dynamic f, String k) {
    final m = f as Map;
    final en = m['${k}_en']?.toString() ?? '';
    final ar = m['${k}_ar']?.toString() ?? '';
    return _ar ? (ar.isNotEmpty ? ar : en) : (en.isNotEmpty ? en : ar);
  }
}
