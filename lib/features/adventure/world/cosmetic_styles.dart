import 'dart:ui';

import 'broomrider/br_variants.dart';

/// Ported from AvatarCustomize.jsx — maps a cosmetic DB row to the
/// concrete renderer styles that drawBroomrider understands.
///
/// React's flow:  cos → hairFrom/topFrom/bottomFrom/accessoryFrom
///                → previewOf (overrides the equipped layer)
///                → drawCharacter(base, hair, top, bottom, accessory)
///                → resolveVariant builds the final RiderVariant.
///
/// Same flow here, with the known-ID tables ported verbatim and the
/// same FNV-1a hash for the fallback palettes.

class HairStyle {
  final String type;
  final Color primary;
  final Color secondary;
  const HairStyle(this.type, this.primary, this.secondary);
}

class TopStyle {
  final Color primary;
  final Color secondary;
  final Color trim;
  final Color? cape;
  const TopStyle(this.primary, this.secondary, this.trim, this.cape);
}

class BottomStyle {
  final Color color;
  const BottomStyle(this.color);
}

class AccessoryStyle {
  final String type;
  final Color color;
  const AccessoryStyle(this.type, this.color);
}

Color _hex(String s) {
  var h = s.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  final n = int.tryParse(h, radix: 16);
  return n == null ? const Color(0xFFFFFFFF) : Color(n);
}

// ── HAIR_KNOWN ────────────────────────────────────────────────────
const _hairKnown = <String, ({String type, String primary, String secondary})>{
  'cos-hair-1': (type: 'messy',      primary: '#2B1E17', secondary: '#1A120D'),
  'cos-hair-2': (type: 'sweep',      primary: '#3B2418', secondary: '#241209'),
  'cos-hair-3': (type: 'high-bun',   primary: '#5C3A22', secondary: '#3E2513'),
  'cos-hair-4': (type: 'twin-tails', primary: '#2A1810', secondary: '#1A0C06'),
  'cos-hair-5': (type: 'ponytail',   primary: '#6B3B22', secondary: '#4A2814'),
  'cos-hair-6': (type: 'hat',        primary: '#8B2E2E', secondary: '#5C1E1E'),
  'cos-hair-7': (type: 'bushy',      primary: '#4A2E1F', secondary: '#2E1A10'),
  'cos-hair-8': (type: 'leaf-crown', primary: '#5C3A22', secondary: '#3E2513'),
};

// ── TOP_KNOWN ─────────────────────────────────────────────────────
const _topKnown = <String, ({String primary, String secondary, String trim, String? cape})>{
  'cos-top-1': (primary: '#4A7AB5', secondary: '#2E4E7E', trim: '#F0CE86', cape: null),
  'cos-top-2': (primary: '#8B4A8B', secondary: '#5C2E5C', trim: '#F7DCA0', cape: '#6B2E6B'),
  'cos-top-3': (primary: '#C4765A', secondary: '#7A3A22', trim: '#F0CE86', cape: '#8B3A1A'),
  'cos-top-4': (primary: '#3E8C82', secondary: '#1F4F4C', trim: '#F0CE86', cape: null),
  'cos-top-5': (primary: '#C06A3E', secondary: '#7A3A22', trim: '#F7DCA0', cape: '#8B4A22'),
  'cos-top-6': (primary: '#5C6BC0', secondary: '#2E3A7E', trim: '#F0CE86', cape: '#3E4A9E'),
};

// ── BOTTOM_COLORS ─────────────────────────────────────────────────
const _bottomColors = <String>[
  '#3B2A1A','#5C2E5C','#2E4E7E','#1F4F4C','#7A3A22','#4A3A6E','#8E2431',
];

// ── ACC_SHAPES / ACC_COLORS ───────────────────────────────────────
const _accShapes = <String>['gem','star','ring','leaf','bell','book'];
const _accColors = <String>['#F5DCA0','#7FD8C8','#E88A9B','#D0E8FF','#E8C87A','#FFE0B8'];

// ── FNV-1a, 32-bit, matches React's hashStr ────────────────────────
int _hashStr(String s) {
  var h = 0x811C9DC5;
  for (var i = 0; i < s.length; i++) {
    h ^= s.codeUnitAt(i);
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

HairStyle? hairFrom(Map<String, dynamic>? cos) {
  if (cos == null) return null;
  final id = cos['id']?.toString();
  if (id == null || id.isEmpty) return null;

  final known = _hairKnown[id];
  if (known != null) {
    return HairStyle(known.type, _hex(known.primary), _hex(known.secondary));
  }
  final k = _hashStr(id);
  const types = ['messy','sweep','bushy','high-bun','twin-tails','ponytail','hat','leaf-crown'];
  const cols = ['#2B1E17','#3B2418','#5C3A22','#2A1810','#6B3B22','#8B2E2E','#4A2E1F','#C4571F'];
  final c = _hex(cols[k % cols.length]);
  return HairStyle(types[k % types.length], c, c);
}

TopStyle? topFrom(Map<String, dynamic>? cos) {
  if (cos == null) return null;
  final id = cos['id']?.toString();
  if (id == null || id.isEmpty) return null;

  final known = _topKnown[id];
  if (known != null) {
    return TopStyle(
      _hex(known.primary),
      _hex(known.secondary),
      _hex(known.trim),
      known.cape == null ? null : _hex(known.cape!),
    );
  }
  // Deterministic palette fallback — matches React's Object.values(TOP_KNOWN)
  final k = _hashStr(id);
  final palettes = _topKnown.values.toList();
  final p = palettes[k % palettes.length];
  return TopStyle(
    _hex(p.primary),
    _hex(p.secondary),
    _hex(p.trim),
    p.cape == null ? null : _hex(p.cape!),
  );
}

BottomStyle? bottomFrom(Map<String, dynamic>? cos) {
  if (cos == null) return null;
  final id = cos['id']?.toString();
  if (id == null || id.isEmpty) return null;
  final k = _hashStr(id);
  return BottomStyle(_hex(_bottomColors[k % _bottomColors.length]));
}

AccessoryStyle? accessoryFrom(Map<String, dynamic>? cos) {
  if (cos == null) return null;
  final id = cos['id']?.toString();
  if (id == null || id.isEmpty) return null;
  final k = _hashStr(id);
  return AccessoryStyle(
    _accShapes[k % _accShapes.length],
    _hex(_accColors[(k >> 3) % _accColors.length]),
  );
}

/// Single source of truth for the rider shown across every adventure
/// screen. Reads the same inputs React does:
///   - `avatar`      → from GET /adventure/avatars/me
///   - `cosmetics`   → from GET /adventure/avatars/cosmetics
///   - `riderKey`    → from SharedPreferences 'adventure_rider'
/// Matches `AvatarCustomize.jsx`'s equippedHair / equippedTop /
/// equippedBottom / equippedAccessory derivation exactly.
RiderVariant buildRiderFromAvatar({
  required Map<String, dynamic>? avatar,
  required List<Map<String, dynamic>> cosmetics,
  required String? riderKey,
}) {
  final byId = <String, Map<String, dynamic>>{
    for (final c in cosmetics) c['id'].toString(): c,
  };

  final hairCos = byId[avatar?['equipped_hair_id']?.toString()];
  final topCos = byId[avatar?['equipped_top_id']?.toString()];
  final bottomCos = byId[avatar?['equipped_bottom_id']?.toString()];

  final hair = hairFrom(hairCos);
  final top = topFrom(topCos);
  final bottom = bottomFrom(bottomCos);

  return resolveVariant(
    variantKey: riderKey,
    code: avatar?['base_code']?.toString(),
    hairType: hair?.type,
    hairColor: hair?.primary,
    topPrimary: top?.primary,
    topTrim: top?.trim,
    topCape: top?.cape,
    bottomColor: bottom?.color,
  );
}
