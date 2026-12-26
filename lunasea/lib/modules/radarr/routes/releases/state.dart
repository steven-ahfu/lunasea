import 'package:flutter/material.dart';
import 'package:lunasea/core.dart';
import 'package:lunasea/modules/radarr.dart';
import 'package:lunasea/types/release_filters.dart';
import 'package:lunasea/types/release_presets.dart';

class RadarrReleasesState extends ChangeNotifier {
  LunaReleaseFilters _filters = LunaReleaseFilters();
  LunaReleaseFilters get filters => _filters;
  set filters(LunaReleaseFilters filters) {
    _filters = filters;
    notifyListeners();
  }

  Future<List<RadarrRelease>>? _releases;
  final int _movieId;

  RadarrReleasesState(BuildContext context, this._movieId) {
    final preset = ReleasePresets(ReleaseService.radarr).initial;
    if (preset != null) {
      _filters = preset.filters;
      _filterType = preset.approvalFor(RadarrReleasesFilter.values, filterType);
    }
    if (context.read<RadarrState>().enabled)
      _releases = context.read<RadarrState>().api!.release.get(
        movieId: _movieId,
      );
  }

  Future<List<RadarrRelease>>? get releases => _releases;
  void refreshReleases(BuildContext context) {
    if (context.read<RadarrState>().enabled)
      _releases = context.read<RadarrState>().api!.release.get(
        movieId: _movieId,
      );
    notifyListeners();
  }

  String _searchQuery = '';
  String get searchQuery => _searchQuery;
  set searchQuery(String searchQuery) {
    _searchQuery = searchQuery;
    notifyListeners();
  }

  RadarrReleasesFilter? _filterType = RadarrDatabase.DEFAULT_FILTERING_RELEASES
      .read();
  RadarrReleasesFilter get filterType => _filterType!;
  set filterType(RadarrReleasesFilter filterType) {
    _filterType = filterType;
    notifyListeners();
  }

  RadarrReleasesSorting? _sortType = RadarrDatabase.DEFAULT_SORTING_RELEASES
      .read();
  RadarrReleasesSorting get sortType => _sortType!;
  set sortType(RadarrReleasesSorting sortType) {
    _sortType = sortType;
    notifyListeners();
  }

  bool? _sortAscending = RadarrDatabase.DEFAULT_SORTING_RELEASES_ASCENDING
      .read();
  bool get sortAscending => _sortAscending!;
  set sortAscending(bool sortAscending) {
    _sortAscending = sortAscending;
    notifyListeners();
  }
}
