import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../services/adventure_api.dart';
import '../widgets/name_inline.dart';
import '../widgets/rider_picker_sheet.dart';
import '../widgets/sound_picker_sheet.dart';
import '../world/broomrider/br_painter.dart';
import '../world/broomrider/br_variants.dart';
import '../world/cosmetic_styles.dart';
import '../widgets/adventure_scaffold.dart';


/// Theme-aware glass fill for the avatar customize chrome.
/// Light mode → warm cream glass; dark mode → deep navy glass.
/// `strong` = more opaque, for the top bar and bottom panel.
Color _avGlass(BuildContext context, {bool strong = false}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  // "strong" is used for chrome — top bar, bottom panel, buttons that
  // sit on top of the sky. Matches AdventureAppBar exactly:
  // 18% cream (light) / 25% navy (dark).
  if (isDark) {
    return strong
        ? const Color(0x400A0818)   // 25% navy — matches AdventureAppBar
        : const Color(0x8C0A081A);  // 55% navy — content tiles
  }
  return strong
      ? const Color(0x2EFBF3DE)       // 18% cream — matches AdventureAppBar
      : const Color(0x73FBF3DE);      // 45% cream — content tiles
}

// ── Palette constants — ported from React's UI / PAL ─────────────
const _goldBright = Color(0xFFF5DCA0);
const _edge       = Color(0x24E8C87A);
const _edgeLit    = Color(0xE6E8C87A);
const _parchment  = Color(0xFFF0E4C8);
const _parchmentD = Color(0x8CF0E4C8);
const _ink        = Color(0xFF1A1208);

/// Native port of React's AvatarCustomize.jsx.
///
/// Fullscreen split: preview canvas on top (mobile), controls below.
/// Inline rider picker, outfit/accessories sections, sub-tabs for
/// the outfit layers, and a grid of cosmetic tiles each rendering
/// its own animated preview.
class AvatarCustomizeScreen extends StatefulWidget {
  const AvatarCustomizeScreen({super.key});
  @override
  State<AvatarCustomizeScreen> createState() => _AvatarCustomizeScreenState();
}

class _AvatarCustomizeScreenState extends State<AvatarCustomizeScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _avatar;
  String? _error;
  List<Map<String, dynamic>> _cosmetics = const [];
  int _gems = 0;
  String _section = 'outfit';   // 'outfit' | 'accessories'
  String _tab = 'hair';         // hair | outfit_top | outfit_bottom
  bool _saving = false;
  String _rider = 'seeker';
  String _name = '';

  late final Ticker _ticker;
  double _time = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      if (mounted) setState(() => _time = d.inMilliseconds / 1000.0);
    })..start();
    _load();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = AdventureApi(context.read<ApiClient>());
    final core = context.read<ApiClient>();

    Map<String, dynamic>? av;
    try { av = await api.myAvatar(); } catch (_) {}

    // Auto-create a base for first-time users (matches React)
    if (av == null || av['base_code'] == null) {
      try {
        final bases = await api.listBases();
        if (bases.isNotEmpty) {
          await api.selectBase(bases.first['id'] as String);
          av = await api.myAvatar();
        }
      } catch (_) {}
    }

    if (av == null) {
      if (mounted) setState(() => _error = context.t('auto.could_not_load_your_avatar'));
      return;
    }

    List<Map<String, dynamic>> cosmetics = const [];
    try { cosmetics = await api.listAllCosmetics(); } catch (_) {}

    int gems = 0;
    try {
      final r = await core.get('/gamification/summary');
      gems = (r.data['gems'] as num?)?.toInt() ?? 0;
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    final storedRider = prefs.getString('adventure_rider') ?? 'seeker';

    if (!mounted) return;
    setState(() {
      _avatar = av;
      _error = null;
      _cosmetics = cosmetics;
      _gems = gems;
      _rider = storedRider;
    });
  }

  String get _activeLayer =>
      _section == 'accessories' ? 'accessory' : _tab;

  String? _equippedFor(String layer) {
    switch (layer) {
      case 'hair':          return _avatar?['equipped_hair_id'] as String?;
      case 'outfit_top':    return _avatar?['equipped_top_id'] as String?;
      case 'outfit_bottom': return _avatar?['equipped_bottom_id'] as String?;
      case 'accessory':     return _avatar?['equipped_accessory_id'] as String?;
    }
    return null;
  }

  List<String> _owned() {
    final raw = _avatar?['owned_cosmetic_ids'];
    if (raw == null) return const [];
    if (raw is List) return raw.cast<String>();
    if (raw is String) {
      try {
        final decoded = raw
            .replaceAll('[', '')
            .replaceAll(']', '')
            .replaceAll('"', '')
            .replaceAll(' ', '');
        return decoded.isEmpty ? const [] : decoded.split(',');
      } catch (_) {}
    }
    return const [];
  }

  Map<String, dynamic>? _byId(String? id) {
    if (id == null) return null;
    for (final c in _cosmetics) {
      if (c['id'] == id) return c;
    }
    return null;
  }

  /// Build the RiderVariant from a set of cosmetic rows.
  /// Matches React's previewOf(): each layer falls back to the
  /// currently equipped cosmetic unless overridden.
  RiderVariant _buildVariant({
    Map<String, dynamic>? hairCos,
    Map<String, dynamic>? topCos,
    Map<String, dynamic>? bottomCos,
  }) {
    final hair = hairFrom(hairCos);
    final top = topFrom(topCos);
    final bottom = bottomFrom(bottomCos);
    return resolveVariant(
      variantKey: _rider,
      hairType: hair?.type,
      hairColor: hair?.primary,
      topPrimary: top?.primary,
      topTrim: top?.trim,
      topCape: top?.cape,
      bottomColor: bottom?.color,
    );
  }

  RiderVariant get _equippedVariant => _buildVariant(
        hairCos: _byId(_equippedFor('hair')),
        topCos: _byId(_equippedFor('outfit_top')),
        bottomCos: _byId(_equippedFor('outfit_bottom')),
      );

  RiderVariant _previewFor(Map<String, dynamic> cos) {
    final layer = cos['layer_type']?.toString();
    return _buildVariant(
      hairCos:   layer == 'hair'          ? cos : _byId(_equippedFor('hair')),
      topCos:    layer == 'outfit_top'    ? cos : _byId(_equippedFor('outfit_top')),
      bottomCos: layer == 'outfit_bottom' ? cos : _byId(_equippedFor('outfit_bottom')),
    );
  }

  Future<void> _equip(String layer, String? cosmeticId) async {
    setState(() => _saving = true);
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final isEquipped = _equippedFor(layer) == cosmeticId;
      final body = {
        'hairId': layer == 'hair'
            ? (isEquipped ? null : cosmeticId)
            : _equippedFor('hair'),
        'topId': layer == 'outfit_top'
            ? (isEquipped ? null : cosmeticId)
            : _equippedFor('outfit_top'),
        'bottomId': layer == 'outfit_bottom'
            ? (isEquipped ? null : cosmeticId)
            : _equippedFor('outfit_bottom'),
        'accessoryId': layer == 'accessory'
            ? (isEquipped ? null : cosmeticId)
            : _equippedFor('accessory'),
      };
      final updated = await api.equipAvatar(body);
      if (mounted) setState(() => _avatar = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('ui.equip_failed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _buy(Map<String, dynamic> cos) async {
    final price = (cos['unlock_price_gems'] as num?)?.toInt() ?? 0;
    final title = cos['title_en'] ?? cos['title_ar'] ?? cos['id'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t('auto.confirm_purchase')),
        content: Text(context.t('ui.buy_for', {'v0': (title).toString(), 'v1': (price).toString()})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.t('adv.cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.t('shop.buy')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      final api = AdventureApi(context.read<ApiClient>());
      await api.buyCosmetic(cos['id'] as String);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${context.t('shop.purchased')} -$price \u{1F48E}')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('ui.buy_failed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return AdventureScaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.circleAlert, size: 48, color: _parchmentD),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _parchment, fontSize: 13),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () {
                    setState(() => _error = null);
                    _load();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0x14E8C87A),
                      border: Border.all(color: const Color(0x47E8C87A)),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      context.t('common.retry'),
                      style: const TextStyle(
                        color: _goldBright,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_avatar == null) {
      return Scaffold(
        body: Center(
          child: Text(
            context.t('common.loading'),
            style: const TextStyle(color: _parchmentD),
          ),
        ),
      );
    }

    final owned = _owned();
    final currentCosmetics = _cosmetics
        .where((c) => c['layer_type'] == _activeLayer)
        .toList();
    final equippedForLayer = _equippedFor(_activeLayer);

    return AdventureScaffold(
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // React mobile grid: 42vh preview, rest is controls
                  final previewH = constraints.maxHeight * 0.42;
                  return Column(
                    children: [
                      SizedBox(
                        height: previewH,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _PreviewPainter(
                            t: _time,
                            variant: _equippedVariant,
                            isDark: Theme.of(context).brightness ==
                                Brightness.dark,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            border: const Border(
                                top: BorderSide(color: _edge)),
                            color: _avGlass(context, strong: true),
                          ),
                          child: _controls(
                            owned,
                            currentCosmetics,
                            equippedForLayer,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          decoration: BoxDecoration(
            color: _avGlass(context, strong: true),
            border: const Border(bottom: BorderSide(color: _edge)),
          ),
          child: Row(
        children: [
          Expanded(
            child: NameInline(
              value: _name.isEmpty ? null : _name,
              loading: false,
              onCommit: (next) async {
                setState(() => _name = next);
              },
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x14E8C87A),
                border: Border.all(color: const Color(0x47E8C87A)),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '\u2190 ${context.t('common.back')}',
                style: const TextStyle(color: _parchment, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0x1AE8C87A),
              border: Border.all(color: const Color(0x4DE8C87A)),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '\u{1F48E} $_gems',
              style: const TextStyle(
                color: _goldBright,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }

  Widget _controls(
    List<String> owned,
    List<Map<String, dynamic>> currentCosmetics,
    String? equippedForLayer,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Inline rider picker ──────────────────────────────
          RiderPickerInline(
            value: _rider,
            onChange: (v) async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('adventure_rider', v);
              if (mounted) setState(() => _rider = v);
            },
            label: context.t('adv.character'),
          ),
          const SizedBox(height: 18),

          // ── Section tabs: Outfit | Accessories ───────────────
          _SectionLabel(context.t('adv.customize')),
          const SizedBox(height: 8),
          _SectionTabs(
            value: _section,
            onChange: (v) => setState(() => _section = v),
          ),
          const SizedBox(height: 18),

          // ── Outfit sub-tabs (hidden on Accessories) ──────────
          if (_section == 'outfit') ...[
            Row(
              children: [
                ('hair', context.t('auto.hair')),
                ('outfit_top', context.t('auto.top')),
                ('outfit_bottom', context.t('auto.bottom')),
              ].map((t) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _OutfitTab(
                        label: t.$2,
                        active: _tab == t.$1,
                        onTap: () => setState(() => _tab = t.$1),
                      ),
                    ),
                  )).toList(),
            ),
            const SizedBox(height: 14),
          ],

          // ── Cosmetic grid ────────────────────────────────────
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: currentCosmetics.length + 1,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.60,
            ),
            itemBuilder: (_, i) {
              if (i == 0) {
                return _NoneTile(
                  active: equippedForLayer == null,
                  enabled: equippedForLayer != null && !_saving,
                  onTap: () {
                    if (equippedForLayer == null) return;
                    _equip(_activeLayer, equippedForLayer);
                  },
                );
              }
              final cos = currentCosmetics[i - 1];
              final id = cos['id'] as String;
              final isOwned = owned.contains(id) ||
                  cos['is_default'] == 1 ||
                  ((cos['unlock_price_gems'] as num?)?.toInt() ?? 0) == 0;
              final isEquipped = equippedForLayer == id;
              return _CosmeticTile(
                time: _time,
                cos: cos,
                variant: _previewFor(cos),
                isOwned: isOwned,
                isEquipped: isEquipped,
                gems: _gems,
                saving: _saving,
                onEquip: () => _equip(_activeLayer, id),
                onBuy: () => _buy(cos),
              );
            },
          ),
          const SizedBox(height: 18),

          // ── Sound ────────────────────────────────────────────
          _SectionLabel(context.t('adv.sound')),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              await showSoundPickerSheet(context);
              if (mounted) setState(() {});
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0x14E8C87A),
                border: Border.all(color: _edge),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                context.t('auto.open_sound_settings'),
                style: TextStyle(color: _goldBright, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // ── Done button ──────────────────────────────────────
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE8A05C), Color(0xFFC4765A)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x59E8A05C),
                    blurRadius: 32,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child:  Text(
                context.t('auto.done_back_to_the_map'),
                style: TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Small building blocks
// ═══════════════════════════════════════════════════════════════════
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        letterSpacing: 2,
        color: Color(0x66F0E4C8),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({required this.value, required this.onChange});
  final String value;
  final ValueChanged<String> onChange;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        border: Border.all(color: const Color(0x24E8C87A)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ('outfit', context.t('auto.outfit')),
          ('accessories', context.t('auto.accessories')),
        ].map((s) {
          final on = value == s.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChange(s.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: on
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFE8A05C), Color(0xFFC4765A)],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: on
                      ? const [
                          BoxShadow(
                            color: Color(0x47E8C87A),
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  s.$2,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: on ? _ink : const Color(0xA6F0E4C8),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _OutfitTab extends StatelessWidget {
  const _OutfitTab({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? const Color(0x24E8C87A) : const Color(0x0AFFFFFF),
          border: Border.all(
            color: active ? _edgeLit : const Color(0x33E8C87A),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? _goldBright : const Color(0xB3F0E4C8),
          ),
        ),
      ),
    );
  }
}

class _NoneTile extends StatelessWidget {
  const _NoneTile({
    required this.active,
    required this.enabled,
    required this.onTap,
  });
  final bool active;
  final bool enabled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        decoration: BoxDecoration(
          color: active
            ? const Color(0x59E8C87A)
            : (Theme.of(context).brightness == Brightness.dark
                ? const Color(0x8C0C0E1E)
                : const Color(0x73FBF3DE)),
          border: Border.all(
            color: active ? _edgeLit : const Color(0x47E8C87A),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.ban, size: 26, color: Color(0x8CF0E4C8)),
            SizedBox(height: 6),
            Text(
              context.t('auto.none'),
              style: TextStyle(
                color: Color(0xA6F0E4C8),
                fontSize: 10,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CosmeticTile extends StatelessWidget {
  const _CosmeticTile({
    required this.time,
    required this.cos,
    required this.variant,
    required this.isOwned,
    required this.isEquipped,
    required this.gems,
    required this.saving,
    required this.onEquip,
    required this.onBuy,
  });
  final double time;
  final Map<String, dynamic> cos;
  final RiderVariant variant;
  final bool isOwned;
  final bool isEquipped;
  final int gems;
  final bool saving;
  final VoidCallback onEquip;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final price = (cos['unlock_price_gems'] as num?)?.toInt() ?? 0;
    final canAfford = gems >= price;

    return Container(
      decoration: BoxDecoration(
        color: isEquipped
            ? const Color(0x59E8C87A)
            : (Theme.of(context).brightness == Brightness.dark
                ? const Color(0x8C0C0E1E)
                : const Color(0x73FBF3DE)),
        border: Border.all(
          color: isEquipped ? _edgeLit : const Color(0x2EE8C87A),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: CustomPaint(
              painter: _TilePainter(
                t: time,
                variant: variant,
                isDark: Theme.of(context).brightness ==
                    Brightness.dark,
              ),
              size: Size.infinite,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  (cos['title_en'] ?? cos['title_ar'] ?? cos['id']).toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _parchment,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 26,
                  child: isOwned
                      ? GestureDetector(
                          onTap: saving ? null : onEquip,
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isEquipped
                                  ? const Color(0xFFE8A05C)
                                  : const Color(0x0DFFFFFF),
                              border: isEquipped
                                  ? null
                                  : Border.all(
                                      color: const Color(0x47E8C87A)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isEquipped ? '\u2713' : context.t('ui.equip').toUpperCase(),
                              style: TextStyle(
                                color: isEquipped ? _ink : _parchment,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        )
                      : GestureDetector(
                          onTap: (canAfford && !saving) ? onBuy : null,
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: canAfford
                                  ? const Color(0xFF7FD8C8)
                                  : const Color(0x407FD8C8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '\u{1F48E} $price',
                              style: TextStyle(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? const Color(0xFF0A0A1A)
                                    : const Color(0xFF241A0E),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Painters — preview + per-tile
// ═══════════════════════════════════════════════════════════════════
class _PreviewPainter extends CustomPainter {
  _PreviewPainter({
    required this.t,
    required this.variant,
    required this.isDark,
  });
  final double t;
  final RiderVariant variant;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Radial background — React: 0.22 gold → 0.14 purple → transparent
    final bgRect = Rect.fromCircle(
      center: Offset(w / 2, h * 0.42),
      radius: (w > h ? w : h) * 0.7,
    );
    final bg = RadialGradient(
      colors: isDark
          ? const [
              Color(0x38E8C87A),
              Color(0x24785AC8),
              Color(0x000A081A),
            ]
          : const [
              Color(0x1FFBF3DE),
              Color(0x14E8C87A),
              Color(0x00FBF3DE),
            ],
      stops: const [0.0, 0.4, 1.0],
    ).createShader(bgRect);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = bg);

    // Sparkles — 48 deterministic dots, every 7th is 2×2
    final sparklePaint = Paint()
      ..color = isDark
          ? const Color(0x80FFF6E0)
          : const Color(0x59B8862F);
    final wI = w.toInt();
    final hI = h.toInt();
    if (wI > 0 && hI > 0) {
      for (var i = 0; i < 48; i++) {
        final sx = ((i * 137 + 23) % wI).toDouble();
        final sy = ((i * 83 + 11) % hI).toDouble();
        final isBig = i % 7 == 0;
        canvas.drawRect(
          Rect.fromLTWH(sx, sy, isBig ? 2 : 1, isBig ? 2 : 1),
          sparklePaint,
        );
      }
    }

    // Rider — 85% of height, baseline at 80%
    final scale = (h * 0.85) / 90;
    canvas.save();
    canvas.translate(w / 2, h * 0.80);
    canvas.scale(scale, scale);

    final trail = <Offset>[];
    for (var i = 0; i < 8; i++) {
      trail.add(Offset(-34.0 - i * 1.1, 4));
    }

    drawBroomrider(
      canvas, 0, 0, t, 0, 0.25,
      variant: variant,
      trail: trail,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter old) =>
      old.t != t || old.variant != variant || old.isDark != isDark;
}

class _TilePainter extends CustomPainter {
  _TilePainter({required this.t, required this.variant, required this.isDark});
  final double t;
  final RiderVariant variant;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Backdrop — dark navy in dark mode, cream in light mode.
    if (isDark) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0x590A081A),
      );
    } else {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0x1FB8862F),
      );
    }

    // Rider — 95% of height, baseline at 86%
    final scale = (h * 0.95) / 90;
    canvas.save();
    canvas.translate(w / 2, h * 0.86);
    canvas.scale(scale, scale);
    drawBroomrider(canvas, 0, 0, t, 0, 0.2, variant: variant);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TilePainter old) =>
      old.t != t || old.variant != variant || old.isDark != isDark;
}
