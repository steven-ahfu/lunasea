import 'package:flutter/material.dart';
import 'package:lunasea/core.dart';
import 'package:lunasea/modules/lidarr.dart';
import 'package:lunasea/types/release_filters.dart';
import 'package:lunasea/types/release_presets.dart';
import 'package:lunasea/widgets/sheets/download_client/button.dart';
import 'package:lunasea/widgets/ui/release_presets_dialog.dart';

class ArtistAlbumReleasesRoute extends StatefulWidget {
  final int albumId;

  const ArtistAlbumReleasesRoute({Key? key, required this.albumId})
    : super(key: key);

  @override
  State<ArtistAlbumReleasesRoute> createState() => _State();
}

class _State extends State<ArtistAlbumReleasesRoute>
    with LunaScrollControllerMixin, LunaLoadCallbackMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<RefreshIndicatorState> _refreshKey =
      GlobalKey<RefreshIndicatorState>();
  Future<List<LidarrReleaseData>>? _future;
  final _preset = ReleasePresets(ReleaseService.lidarr).initial;
  late LunaReleaseFilters _filters = _preset?.filters ?? LunaReleaseFilters();

  // Keep preset visibility local to the search, preserving the manual setting.
  late bool? _presetVisibility = _preset == null
      ? null
      : _preset.approval == 'approved';

  bool _hideRejected(LidarrState state) =>
      _presetVisibility ?? state.hideRejectedReleases;

  Future<void> _presets() async {
    final state = context.read<LidarrState>();
    final preset = await showDialog<ReleasePreset>(
      context: context,
      builder: (_) => ReleasePresetsDialog(
        service: ReleaseService.lidarr,
        current: ReleasePreset(
          _filters,
          _hideRejected(state) ? 'approved' : 'all',
        ),
      ),
    );
    if (!mounted || preset == null) return;
    setState(() {
      _filters = preset.filters;
      _presetVisibility = preset.approval == 'approved';
    });
    if (scrollController.hasClients) scrollController.jumpTo(0);
  }

  @override
  Future<void> loadCallback() async {
    final _api = LidarrAPI.from(LunaProfile.current);
    setState(() {
      _future = _api.getReleases(widget.albumId);
    });
    //Clear the search filter using a microtask
    Future.microtask(
      () => context.read<LidarrState>().searchReleasesFilter = '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LidarrReleaseData>>(
      future: _future,
      builder: (context, snapshot) => LunaScaffold(
        scaffoldKey: _scaffoldKey,
        body: _body(snapshot),
        appBar: _appBar(
          snapshot.connectionState == ConnectionState.done
              ? snapshot.data
              : null,
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar(List<LidarrReleaseData>? releases) {
    return LunaAppBar(
      title: 'Releases',
      scrollControllers: [scrollController],
      bottom: LidarrReleasesSearchBar(
        scrollController: scrollController,
        releases: releases,
        filters: _filters,
        hideRejected: _hideRejected(context.watch<LidarrState>()),
        onVisibilityChanged: (hide) {
          if (_presetVisibility == null) {
            context.read<LidarrState>().hideRejectedReleases = hide;
          } else {
            setState(() => _presetVisibility = hide);
          }
        },
        onFiltersChanged: (filters) => setState(() => _filters = filters),
      ),
      actions: [
        IconButton(
          tooltip: 'lunasea.FilterPresets'.tr(),
          icon: const Icon(Icons.bookmarks_outlined),
          onPressed: _presets,
        ),
        const DownloadClientButton(),
      ],
    );
  }

  Widget _body(AsyncSnapshot<List<LidarrReleaseData>> snapshot) {
    return LunaRefreshIndicator(
      context: context,
      key: _refreshKey,
      onRefresh: loadCallback,
      child: switch (snapshot.connectionState) {
        ConnectionState.done when snapshot.hasData => _list(
          snapshot.requireData,
        ),
        ConnectionState.done => LunaMessage.error(
          onTap: () => _refreshKey.currentState?.show(),
        ),
        _ => const LunaLoader(),
      },
    );
  }

  Widget _list(List<LidarrReleaseData> releases) {
    if (releases.isEmpty)
      return LunaMessage(
        text: 'No Releases Found',
        buttonText: 'Refresh',
        onTap: _refreshKey.currentState?.show,
      );
    return Consumer<LidarrState>(
      builder: (context, state, _) {
        final filtered = _filterAndSort(releases, state);
        if (filtered.isEmpty)
          return LunaListView(
            controller: scrollController,
            children: [
              LunaMessage.inList(text: 'lunasea.ReleaseFilterNoMatches'.tr()),
            ],
          );
        return LunaListViewBuilder(
          controller: scrollController,
          itemCount: filtered.length,
          itemBuilder: (context, index) => LidarrReleasesTile(
            key: ObjectKey(filtered[index]),
            release: filtered[index],
          ),
        );
      },
    );
  }

  List<LidarrReleaseData> _filterAndSort(
    List<LidarrReleaseData> releases,
    LidarrState state,
  ) {
    final query = state.searchReleasesFilter.toLowerCase();
    final filtered = releases.where((release) {
      if (_hideRejected(state) && !release.approved) return false;
      if (query.isNotEmpty && !release.title.toLowerCase().contains(query))
        return false;
      return _filters.matches(release.lunaFilterData);
    }).toList();
    return state.sortReleasesType.sort(filtered, state.sortReleasesAscending);
  }
}
