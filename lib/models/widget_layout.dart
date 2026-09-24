/// Where a widget can be placed.
enum WidgetZone {
  sidebar, // Desktop sidebar or mobile drawer
  bottomBar, // Mobile bottom nav
  homeGrid, // Home screen grid
  hidden, // Installed but not shown
}

class WidgetPlacement {
  const WidgetPlacement({
    required this.widgetId,
    required this.zone,
    required this.order,
  });

  factory WidgetPlacement.fromJson(Map<String, dynamic> json) {
    return WidgetPlacement(
      widgetId: json['widgetId']?.toString() ?? '',
      zone: _zoneFromString(json['zone']?.toString()),
      order: (json['order'] as num?)?.toInt() ?? 0,
    );
  }
  final String widgetId;
  final WidgetZone zone;
  final int order;

  Map<String, dynamic> toJson() => {
        'widgetId': widgetId,
        'zone': zone.name,
        'order': order,
      };

  WidgetPlacement copyWith({
    String? widgetId,
    WidgetZone? zone,
    int? order,
  }) {
    return WidgetPlacement(
      widgetId: widgetId ?? this.widgetId,
      zone: zone ?? this.zone,
      order: order ?? this.order,
    );
  }

  static WidgetZone _zoneFromString(String? s) {
    switch (s) {
      case 'sidebar':
        return WidgetZone.sidebar;
      case 'bottomBar':
        return WidgetZone.bottomBar;
      case 'homeGrid':
        return WidgetZone.homeGrid;
      case 'hidden':
        return WidgetZone.hidden;
      default:
        return WidgetZone.homeGrid;
    }
  }
}

/// The complete layout of all widgets for a user.
class UserLayout {
  const UserLayout({
    required this.placements,
    this.version = '1.0',
  });

  factory UserLayout.empty() => const UserLayout(
        placements: [],
        version: '1.0',
      );

  factory UserLayout.fromJson(Map<String, dynamic> json) {
    final raw = json['placements'];
    final list = (raw is List ? raw : const [])
        .whereType<Map>()
        .map((p) => WidgetPlacement.fromJson(Map<String, dynamic>.from(p)))
        .toList();
    return UserLayout(
      placements: list,
      version: json['version']?.toString() ?? '1.0',
    );
  }
  final List<WidgetPlacement> placements;
  final String version;

  Map<String, dynamic> toJson() => {
        'placements': placements.map((p) => p.toJson()).toList(),
        'version': version,
      };

  /// Get all widgets in a specific zone, sorted by order.
  List<WidgetPlacement> inZone(WidgetZone zone) {
    final filtered = placements.where((p) => p.zone == zone).toList();
    filtered.sort((a, b) => a.order.compareTo(b.order));
    return filtered;
  }

  /// Add or update a placement.
  UserLayout upsert(WidgetPlacement placement) {
    final newList = <WidgetPlacement>[];
    var found = false;
    for (final p in placements) {
      if (p.widgetId == placement.widgetId) {
        newList.add(placement);
        found = true;
      } else {
        newList.add(p);
      }
    }
    if (!found) newList.add(placement);
    return UserLayout(placements: newList, version: version);
  }

  /// Remove a placement.
  UserLayout remove(String widgetId) {
    return UserLayout(
      placements: placements.where((p) => p.widgetId != widgetId).toList(),
      version: version,
    );
  }

  /// Reorder all placements in a zone (0-indexed).
  UserLayout reorderZone(WidgetZone zone, List<String> orderedIds) {
    final newList = <WidgetPlacement>[];
    for (final p in placements) {
      if (p.zone != zone) {
        newList.add(p);
        continue;
      }
      final idx = orderedIds.indexOf(p.widgetId);
      newList.add(p.copyWith(order: idx >= 0 ? idx : p.order));
    }
    return UserLayout(placements: newList, version: version);
  }
}
