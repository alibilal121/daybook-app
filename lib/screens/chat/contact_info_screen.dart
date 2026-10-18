import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';
import 'manage_members_screen.dart';

/// Contact Info — mirrors React's /chat/:id/info page.
/// Loads `/chat/conversations/:id/info` + shared media.
class ContactInfoScreen extends StatefulWidget {
  const ContactInfoScreen({super.key, required this.conversationId});
  final int conversationId;

  @override
  State<ContactInfoScreen> createState() => _ContactInfoScreenState();
}

class _ContactInfoScreenState extends State<ContactInfoScreen> {
  Map<String, dynamic>? _info;
  List<dynamic> _media = [];
  List<dynamic> _files = [];
  bool _loading = true;
  String _tab = 'media';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = context.read<ChatProvider>().api;
    try {
      final results = await Future.wait([
        api
            .get('/chat/conversations/${widget.conversationId}/info')
            .then((r) => r.data)
            .catchError((_) => null),
        api
            .get('/chat/conversations/${widget.conversationId}/media',
                queryParams: {'type': 'image'})
            .then((r) => r.data)
            .catchError((_) => <dynamic>[]),
        api
            .get('/chat/conversations/${widget.conversationId}/media',
                queryParams: {'type': 'file'})
            .then((r) => r.data)
            .catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _info = results[0] as Map<String, dynamic>?;
        _media = (results[1] as List?) ?? [];
        _files = (results[2] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _renameGroup(String title) async {
    final ctrl = TextEditingController(text: title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
        title: Text(context.t('auto.rename_group')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(hintText: context.t('chat.groupName')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.t('common.cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(context.t('common.save'))),
        ],
      ),
    );
    ctrl.dispose();
    if (newTitle == null || newTitle.isEmpty || !mounted) return;
    final chat = context.read<ChatProvider>();
    final ok = await chat.renameGroup(widget.conversationId, newTitle);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('auto.renamed'))));
      await _load();
    }
  }

  void _openLightbox(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.of(ctx).pop(),
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4,
          child: Center(child: Image.network(url, fit: BoxFit.contain)),
        ),
      ),
    );
  }

  Future<void> _openFile(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(backgroundColor: c.surface),
        body: const DbContactInfoShimmer(),
      );
    }
    if (_info == null) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(backgroundColor: c.surface),
        body: Center(
          child: Text(
            context.t('chat.notFound'),
            style: DbType.body.copyWith(color: c.textMuted),
          ),
        ),
      );
    }

    final conv = _info!['conversation'] as Map<String, dynamic>? ?? {};
    final participants = (_info!['participants'] as List?) ?? [];
    final counts = _info!['counts'] as Map<String, dynamic>? ?? {};
    final isGroup = conv['type'] == 'group';
    final chat = context.read<ChatProvider>();
    final myId = chat.myUserId;
    final role = chat.conversationById(widget.conversationId)?.myRole ??
        (conv['myRole'] as String?);
    final canManage = role == 'owner' || role == 'admin';

    Map<String, dynamic>? other;
    for (final p in participants) {
      if (p['id'] != myId) {
        other = p as Map<String, dynamic>;
        break;
      }
    }

    final title = (conv['title'] as String?)?.trim().isNotEmpty == true
        ? conv['title'] as String
        : (other?['username'] as String? ?? context.t('nav.chat'));

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        title: Text(context.t(isGroup ? 'chat.groupInfo' : 'chat.menu.contactInfo'),
            style: DbType.titleLg.copyWith(color: c.text)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: c.primary,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ── Hero: avatar + name ──
            Container(
              padding: const EdgeInsets.symmetric(vertical: DbSpace.x6),
              alignment: Alignment.center,
              child: Column(
                children: [
                  ChatAvatar(
                    name: title,
                    isGroup: isGroup,
                    avatarUrl: conv['avatarUrl'] as String?,
                    size: 80,
                  ),
                  const SizedBox(height: DbSpace.x3),
                  Text(title, style: DbType.titleLg.copyWith(color: c.text)),
                  if (!isGroup && other != null) ...[
                    const SizedBox(height: 4),
                    Text('@${other['username']}',
                        style: DbType.caption.copyWith(color: c.textMuted)),
                  ],
                  if (isGroup)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        context.t('chat.members', {'n': '${counts['members'] ?? 0}'}),
                        style: DbType.caption.copyWith(color: c.textMuted),
                      ),
                    ),
                ],
              ),
            ),

            if (isGroup && canManage)
              Container(
                color: c.surface,
                child: Column(children: [
                  _ActionRow(
                    icon: LucideIcons.pencil,
                    label: context.t('auto.rename_group'),
                    palette: c,
                    onTap: () => _renameGroup(title),
                  ),
                  _ActionRow(
                    icon: LucideIcons.users,
                    label: context.t('auto.manage_members'),
                    palette: c,
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(
                        builder: (_) => ManageMembersScreen(conversationId: widget.conversationId)));
                      if (mounted) await _load();
                    },
                  ),
                ]),
              ),

            // ── Group participants ──
            if (isGroup && participants.isNotEmpty) ...[
              Container(
                color: c.surface,
                padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
                child: Column(
                  children: participants.map<Widget>((p) {
                    final pMap = p as Map<String, dynamic>;
                    final role = (pMap['role'] as String?) ?? 'member';
                    final isMe = pMap['id'] == myId;
                    return ListTile(
                      leading: ChatAvatar(
                        name: (pMap['username'] as String?) ?? '?',
                        avatarUrl: pMap['avatar'] as String?,
                        size: 40,
                      ),
                      title: Text(
                        (pMap['username'] as String?) ?? '',
                        style: DbType.body.copyWith(color: c.text),
                      ),
                      trailing: role == 'member' && !isMe
                          ? null
                          : DbPill(
                              label: isMe
                                  ? context.t('chat.you')
                                  : context.t(role == 'owner' ? 'auto.owner' : 'auto.admin'),
                              color: c.primary,
                              filled: false,
                            ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // ── Counts strip ──
            Container(
              color: c.surface,
              padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _CountCell(
                    icon: LucideIcons.image,
                    value: counts['images'] ?? 0,
                    label: context.t('chat.photo'),
                    palette: c,
                    onTap: () => setState(() => _tab = 'media'),
                  ),
                  _CountCell(
                    icon: LucideIcons.fileText,
                    value: counts['files'] ?? 0,
                    label: context.t('chat.file'),
                    palette: c,
                    onTap: () => setState(() => _tab = 'files'),
                  ),
                  _CountCell(
                    icon: LucideIcons.messageCircle,
                    value: counts['total'] ?? 0,
                    label: context.t('chat.messages'),
                    palette: c,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ── Actions ──
            Container(
              color: c.surface,
              child: Column(
                children: [
                  _ActionRow(
                    icon: (conv['muted'] == true)
                        ? LucideIcons.bellOff
                        : LucideIcons.bell,
                    label: (conv['muted'] == true)
                        ? context.t('chat.menu.unmute')
                        : context.t('chat.menu.muteNotifications'),
                    palette: c,
                    onTap: () async {
                      final chat = context.read<ChatProvider>();
                      final now = conv['muted'] != true;
                      await chat.muteConversation(widget.conversationId, now);
                      _load();
                    },
                  ),
                  _ActionRow(
                    icon: LucideIcons.flag,
                    label: context.t('chat.menu.report'),
                    palette: c,
                    onTap: () async {
                      final chat = context.read<ChatProvider>();
                      final ok =
                          await chat.reportConversation(widget.conversationId);
                      if (ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(context.t('chat.menu.reported')),
                        ));
                      }
                    },
                  ),
                  if (!isGroup && other != null)
                    _ActionRow(
                      icon: LucideIcons.ban,
                      label: context.t('chat.menu.block'),
                      destructive: true,
                      palette: c,
                      onTap: () async {
                        final chat = context.read<ChatProvider>();
                        final ok = await chat.blockUser(other!['id'] as int);
                        if (ok && context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                  _ActionRow(
                    icon: LucideIcons.trash2,
                    label: context.t('chat.menu.deleteChat'),
                    destructive: true,
                    palette: c,
                    onTap: () async {
                      final chat = context.read<ChatProvider>();
                      final ok =
                          await chat.deleteConversation(widget.conversationId);
                      if (ok && context.mounted) Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ── Tabs ──
            Container(
              color: c.surface,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x2),
                    child: Row(
                      children: [
                        _TabBtn(
                          label:
                              '${context.t('chat.photo')} (${counts['images'] ?? 0})',
                          active: _tab == 'media',
                          onTap: () => setState(() => _tab = 'media'),
                        ),
                        const SizedBox(width: DbSpace.x4),
                        _TabBtn(
                          label:
                              '${context.t('chat.file')} (${counts['files'] ?? 0})',
                          active: _tab == 'files',
                          onTap: () => setState(() => _tab = 'files'),
                        ),
                      ],
                    ),
                  ),
                  if (_tab == 'media')
                    _media.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(DbSpace.x6),
                            child: Text(
                              context.t('chat.noMessagesFound'),
                              style:
                                  DbType.caption.copyWith(color: c.textMuted),
                            ),
                          )
                        : GridView.count(
                            crossAxisCount: 3,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 2,
                            crossAxisSpacing: 2,
                            padding: const EdgeInsets.all(2),
                            children: _media.map<Widget>((m) {
                              final url = m['attachmentUrl'] as String?;
                              if (url == null) return const SizedBox.shrink();
                              return GestureDetector(
                                onTap: () => _openLightbox(url),
                                child: Image.network(url,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        Container(color: c.surfaceAlt)),
                              );
                            }).toList(),
                          ),
                  if (_tab == 'files')
                    _files.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(DbSpace.x6),
                            child: Text(
                              context.t('chat.noMessagesFound'),
                              style:
                                  DbType.caption.copyWith(color: c.textMuted),
                            ),
                          )
                        : Column(
                            children: _files.map<Widget>((f) {
                              final url = f['attachmentUrl'] as String? ?? '';
                              final fname = url.split('/').last;
                              return ListTile(
                                onTap:
                                    url.isEmpty ? null : () => _openFile(url),
                                leading: Icon(LucideIcons.fileText,
                                    color: c.primary),
                                title: Text(fname,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: DbType.body.copyWith(color: c.text)),
                                subtitle: Text(
                                  '${f['senderUsername'] ?? ''}',
                                  style: DbType.caption
                                      .copyWith(color: c.textMuted),
                                ),
                                trailing: Icon(LucideIcons.download,
                                    size: 18, color: c.textMuted),
                              );
                            }).toList(),
                          ),
                ],
              ),
            ),
            const SizedBox(height: DbSpace.x6),
          ],
        ),
      ),
    );
  }
}

class _CountCell extends StatelessWidget {
  const _CountCell({
    required this.icon,
    required this.value,
    required this.label,
    required this.palette,
    this.onTap,
  });
  final IconData icon;
  final dynamic value;
  final String label;
  final DbColors palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x4, vertical: DbSpace.x2),
        child: Column(
          children: [
            Icon(icon, size: 22, color: palette.primary),
            const SizedBox(height: 4),
            Text('$value', style: DbType.titleLg.copyWith(color: palette.text)),
            const SizedBox(height: 2),
            Text(label,
                style: DbType.label
                    .copyWith(color: palette.textMuted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.destructive = false,
  });
  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final fg = destructive ? palette.danger : palette.text;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x5, vertical: DbSpace.x3 + 2),
        child: Row(
          children: [
            Icon(icon,
                size: 20,
                color: destructive ? palette.danger : palette.textMuted),
            const SizedBox(width: DbSpace.x4),
            Expanded(
              child: Text(label,
                  style: DbType.bodyLg
                      .copyWith(color: fg, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabBtn extends StatelessWidget {
  const _TabBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x4, vertical: DbSpace.x2),
        decoration: BoxDecoration(
          color:
              active ? c.primary.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: DbRadius.rPill,
        ),
        child: Text(
          label,
          style: DbType.label.copyWith(
            color: active ? c.primary : c.textMuted,
            fontSize: 12,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}
