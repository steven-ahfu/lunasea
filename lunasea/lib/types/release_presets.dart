import 'package:lunasea/database/tables/lunasea.dart';
import 'package:lunasea/types/release_filters.dart';

enum ReleaseService { sonarr, radarr, chaptarr, lidarr }

class ReleasePreset {
  final LunaReleaseFilters filters;
  final String approval;

  const ReleasePreset(this.filters, this.approval);

  T approvalFor<T extends Enum>(Iterable<T> options, T fallback) =>
      options.firstWhere((e) => e.name == approval, orElse: () => fallback);

  Map<String, dynamic> toMap() => {
    'approval': approval,
    'filters': {
      for (final entry in filters.selections.entries)
        entry.key.name: {for (final o in entry.value) o.key: o.label},
    },
  };

  factory ReleasePreset.fromMap(Map data) {
    final selections = <LunaReleaseFilter, Set<LunaReleaseFilterOption>>{};
    for (final filter in LunaReleaseFilter.values) {
      final values = data['filters']?[filter.name];
      if (values is Map) {
        selections[filter] = {
          for (final entry in values.entries)
            LunaReleaseFilterOption(entry.key, entry.value),
        };
      }
    }
    return ReleasePreset(
      LunaReleaseFilters(selections: selections),
      data['approval'],
    );
  }
}

class ReleasePresets {
  static const _table = LunaSeaDatabase.RELEASE_FILTER_PRESETS;
  final String _key;
  final items = <String, ReleasePreset>{};
  String? defaultName;
  ReleasePreset? get initial => items[defaultName];

  ReleasePresets(ReleaseService service)
    : _key = '${service.name}:${LunaSeaDatabase.ENABLED_PROFILE.read()}' {
    final data = _table.read()[_key];
    if (data == null) return;
    defaultName = data['default'];
    (data['items'] as Map).forEach((name, value) {
      items[name] = ReleasePreset.fromMap(value);
    });
  }

  bool available(String name, {String? except}) =>
      name.trim().isNotEmpty &&
      !items.keys.any(
        (k) => k != except && k.toLowerCase() == name.trim().toLowerCase(),
      );

  void save(String name, ReleasePreset preset) {
    items[name] = preset;
    _write();
  }

  void rename(String old, String name) {
    final preset = items.remove(old)!;
    if (defaultName == old) defaultName = name;
    save(name, preset);
  }

  void delete(String name) {
    items.remove(name);
    if (defaultName == name) defaultName = null;
    _write();
  }

  void toggleDefault(String name) {
    defaultName = defaultName == name ? null : name;
    _write();
  }

  void _write() => _table.update({
    ..._table.read(),
    _key: {
      'default': defaultName,
      'items': items.map((name, preset) => MapEntry(name, preset.toMap())),
    },
  });
}
