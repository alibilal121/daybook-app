import 'package:flutter/material.dart';

import 'br_colors.dart';

/// Mirrors BROOMRIDER_VARIANTS in broomrider.js.
class RiderVariant {
  final String id;
  final String label;
  final Color skin;
  final Color hair;
  final String hairStyle;   // messy | sweep | bushy
  final Color robe;
  final Color trim;
  final Color? knit;
  final Color? cape;
  final Color scarfA;
  final Color scarfB;
  final bool glasses;
  final bool freckles;
  final String pose;        // reach | grip | wand
  final bool wand;
  final bool book;
  final String? companion;  // owl | cat | rat | null
  final double leanBias;
  final Color wood;

  // Derived
  late final Color robeDark   = darken(robe, 34);
  late final Color robeLight  = lighten(robe, 22);
  late final Color hairDark   = darken(hair, 34);
  late final Color hairLight  = lighten(hair, 34);
  late final Color skinShade  = darken(skin, 30);
  late final Color scarfDark  = darken(scarfA, 28);
  late final Color capeColor  = cape ?? darken(robe, 22);
  final Color eye;

  RiderVariant({
    required this.id,
    required this.label,
    required this.skin,
    required this.hair,
    required this.hairStyle,
    required this.robe,
    required this.trim,
    this.knit,
    this.cape,
    required this.scarfA,
    required this.scarfB,
    this.glasses = false,
    this.freckles = false,
    required this.pose,
    this.wand = false,
    this.book = false,
    this.companion,
    this.leanBias = 0.0,
    required this.wood,
    this.eye = const Color(0xFF2E5E3A),
  });

  RiderVariant copy() => RiderVariant(
    id: id, label: label, skin: skin, hair: hair, hairStyle: hairStyle,
    robe: robe, trim: trim, knit: knit, cape: cape,
    scarfA: scarfA, scarfB: scarfB,
    glasses: glasses, freckles: freckles, pose: pose,
    wand: wand, book: book, companion: companion, leanBias: leanBias,
    wood: wood, eye: eye,
  );
}

const _gold = Color(0xFFE8C87A);

final seeker = RiderVariant(
  id: 'seeker',
  label: 'The Seeker',
  skin: const Color(0xFFF0C49C),
  hair: const Color(0xFF241A14),
  hairStyle: 'messy',
  robe: const Color(0xFF2C2B44),
  trim: _gold,
  cape: const Color(0xFF1F1E34),
  scarfA: const Color(0xFF8E2431),
  scarfB: _gold,
  glasses: true,
  pose: 'reach',
  companion: 'owl',
  leanBias: 0.11,
  wood: const Color(0xFF6E4223),
);

final keeper = RiderVariant(
  id: 'keeper',
  label: 'The Keeper',
  skin: const Color(0xFFF4CFAE),
  hair: const Color(0xFFC4571F),
  hairStyle: 'sweep',
  robe: const Color(0xFF3B2A2A),
  trim: const Color(0xFFC9A15A),
  knit: const Color(0xFF7C2B2B),
  cape: const Color(0xFF251A1A),
  scarfA: const Color(0xFF8E2431),
  scarfB: _gold,
  freckles: true,
  pose: 'grip',
  companion: 'rat',
  leanBias: -0.03,
  wood: const Color(0xFF8A5A2E),
);

final scholar = RiderVariant(
  id: 'scholar',
  label: 'The Scholar',
  skin: const Color(0xFFEFC79F),
  hair: const Color(0xFF6B4226),
  hairStyle: 'bushy',
  robe: const Color(0xFF2E3440),
  trim: _gold,
  cape: const Color(0xFF1F2530),
  scarfA: const Color(0xFF8E2431),
  scarfB: _gold,
  pose: 'wand',
  wand: true,
  companion: 'cat',
  book: true,
  leanBias: 0.02,
  wood: const Color(0xFF5E3C22),
);

const _hairTypeMap = {
  'short': 'messy', 'messy': 'messy', 'spiky': 'messy',
  'side-swept': 'sweep', 'sweep': 'sweep', 'bob': 'sweep',
  'long': 'bushy', 'curly': 'bushy', 'bushy': 'bushy', 'afro': 'bushy',
};

/// Ported from `resolveVariant()` in broomrider.js:149.
RiderVariant resolveVariant({
  String? variantKey,
  String? code,
  Color? skinOverride,
  Color? hairColor,
  String? hairType,
  Color? topPrimary,
  Color? topTrim,
  Color? topCape,
  Color? bottomColor,
  Color? bottomAccent,
  Object? accessory,
}) {
  final key = variantKey ?? (code == 'girl' ? 'scholar' : 'seeker');
  final template = switch (key) {
    'keeper'  => keeper,
    'scholar' => scholar,
    _         => seeker,
  };
  final v = template.copy();

  // Hair style remap
  final style = _hairTypeMap[hairType];
  if (style != null) {
    // copy the style field — we need a mutable way; simplest: build new
    return _withOverrides(v,
      skinOverride: skinOverride,
      hairColor: hairColor,
      hairStyle: style,
      topPrimary: topPrimary,
      topTrim: topTrim,
      topCape: topCape,
      bottomColor: bottomColor,
      bottomAccent: bottomAccent,
      accessory: accessory,
    );
  }

  return _withOverrides(v,
    skinOverride: skinOverride,
    hairColor: hairColor,
    hairStyle: null,
    topPrimary: topPrimary,
    topTrim: topTrim,
    topCape: topCape,
    bottomColor: bottomColor,
    bottomAccent: bottomAccent,
    accessory: accessory,
  );
}

RiderVariant _withOverrides(
  RiderVariant v, {
  Color? skinOverride,
  Color? hairColor,
  String? hairStyle,
  Color? topPrimary,
  Color? topTrim,
  Color? topCape,
  Color? bottomColor,
  Color? bottomAccent,
  Object? accessory,
}) {
  String? companion = v.companion;
  if (accessory == 'none' || accessory == false) {
    companion = null;
  } else if (accessory is String && ['owl', 'cat', 'rat'].contains(accessory)) {
    companion = accessory;
  }

  return RiderVariant(
    id: v.id,
    label: v.label,
    skin: skinOverride ?? v.skin,
    hair: hairColor ?? v.hair,
    hairStyle: hairStyle ?? v.hairStyle,
    robe: topPrimary ?? v.robe,
    trim: topTrim ?? v.trim,
    knit: v.knit,
    cape: topCape ?? v.cape,
    scarfA: bottomColor ?? v.scarfA,
    scarfB: bottomAccent ?? v.scarfB,
    glasses: v.glasses,
    freckles: v.freckles,
    pose: v.pose,
    wand: v.wand,
    book: v.book,
    companion: companion,
    leanBias: v.leanBias,
    wood: v.wood,
    eye: v.eye,
  );
}
