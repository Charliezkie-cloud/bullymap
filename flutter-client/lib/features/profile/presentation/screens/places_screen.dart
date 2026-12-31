import 'dart:async';

import 'package:bullymap/data/models/user_place.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:bullymap/features/profile/presentation/place_navigation.dart';
import 'package:bullymap/features/profile/presentation/widgets/places_pager.dart';
import 'package:bullymap/features/profile/presentation/widgets/user_place_tile.dart';
import 'package:bullymap/widgets/skeleton_views.dart';
import 'package:material_ui/material_ui.dart';

const _placesPageSize = 15;

final _skeletonPlaces = List<UserPlace>.generate(
  8,
  (index) => UserPlace(
    id: 'skeleton-$index',
    name: 'Skeleton Place',
    address: '123 Skeleton Street, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
    timestamp: DateTime(2026, 12, 8),
  ),
);

class PlacesScreen extends StatefulWidget {
  final UserPlacesRepository? repository;

  const PlacesScreen({super.key, this.repository});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  late final UserPlacesRepository _repository;
  StreamSubscription<List<UserPlace>>? _favoritesSub;
  StreamSubscription<List<UserPlace>>? _historySub;
  List<UserPlace>? _favorites;
  List<UserPlace>? _history;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? UserPlacesRepository.instance;
    _watchPlaces();
  }

  void _watchPlaces() {
    _favoritesSub?.cancel();
    _historySub?.cancel();

    _favoritesSub = _repository
        .watchFavorites(limit: null)
        .listen(
          (places) {
            if (!mounted) return;
            setState(() => _favorites = places);
          },
          onError: (Object error) {
            debugPrint('Favorites load failed: $error');
            if (!mounted) return;
            setState(() => _errorMessage = "Couldn't load your places.");
          },
        );

    _historySub = _repository
        .watchHistory(limit: null)
        .listen(
          (places) {
            if (!mounted) return;
            setState(() => _history = places);
          },
          onError: (Object error) {
            debugPrint('History load failed: $error');
            if (!mounted) return;
            setState(() => _errorMessage = "Couldn't load your places.");
          },
        );
  }

  void _retryPlaces() {
    setState(() {
      _favorites = null;
      _history = null;
      _errorMessage = null;
    });
    _watchPlaces();
  }

  void _openPlace(UserPlace place) {
    openPlaceOnMap(context, place);
    Navigator.of(context).pop();
  }

  Future<void> _removeFavorite(UserPlace place) async {
    try {
      await _repository.removeFavorite(place.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Removed from favorites')));
    } catch (error) {
      debugPrint('Favorite removal failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't remove this favorite. Please try again."),
        ),
      );
    }
  }

  Future<void> _removeHistory(UserPlace place) async {
    try {
      await _repository.removeHistory(place.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Removed from history')));
    } catch (error) {
      debugPrint('History removal failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Couldn't remove this place from history. Please try again.",
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _favoritesSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Places'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Favorites'),
              Tab(text: 'Recent history'),
            ],
          ),
        ),
        body: SafeArea(top: false, child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    final errorMessage = _errorMessage;
    if (errorMessage != null) {
      return _PlacesError(message: errorMessage, onRetry: _retryPlaces);
    }

    final favorites = _favorites;
    final history = _history;
    if (favorites == null || history == null) {
      return const _PlacesSkeleton();
    }

    return TabBarView(
      children: [
        _PlacesPage(
          key: const PageStorageKey('favorites'),
          listKey: 'favorites',
          places: favorites,
          emptyMessage: 'No favorite places yet.',
          emptyIcon: Icons.star_border_rounded,
          onPlaceTap: _openPlace,
          onRemove: _removeFavorite,
        ),
        _PlacesPage(
          key: const PageStorageKey('history'),
          listKey: 'history',
          places: history,
          emptyMessage: 'No recent places yet.',
          emptyIcon: Icons.history,
          showTimestamp: true,
          onPlaceTap: _openPlace,
          onRemove: _removeHistory,
          removeTooltip: 'Remove from history',
        ),
      ],
    );
  }
}

class _PlacesPage extends StatefulWidget {
  const _PlacesPage({
    super.key,
    required this.listKey,
    required this.places,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.onPlaceTap,
    this.onRemove,
    this.removeTooltip = 'Remove from favorites',
    this.showTimestamp = false,
  });

  final String listKey;
  final List<UserPlace> places;
  final String emptyMessage;
  final IconData emptyIcon;
  final ValueChanged<UserPlace> onPlaceTap;
  final ValueChanged<UserPlace>? onRemove;
  final String removeTooltip;
  final bool showTimestamp;

  @override
  State<_PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<_PlacesPage>
    with AutomaticKeepAliveClientMixin {
  int _page = 0;

  int get _pageCount => (widget.places.length / _placesPageSize).ceil();

  // Keeps the page a tab is on while the user checks the other tab.
  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(covariant _PlacesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_pageCount > 0 && _page >= _pageCount) {
      _page = _pageCount - 1;
    }
  }

  void _selectPage(int page) {
    setState(() => _page = page);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (widget.places.isEmpty) {
      return _PlacesEmpty(message: widget.emptyMessage, icon: widget.emptyIcon);
    }

    final start = _page * _placesPageSize;
    final end = start + _placesPageSize < widget.places.length
        ? start + _placesPageSize
        : widget.places.length;
    final places = widget.places.sublist(start, end);

    return Column(
      children: [
        PlacesPager(
          page: _page,
          pageCount: _pageCount,
          onPageSelected: _selectPage,
        ),
        Expanded(
          child: ListView.separated(
            key: ValueKey('${widget.listKey}-$_page'),
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: places.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, indent: 16, endIndent: 16),
            itemBuilder: (context, index) {
              final place = places[index];
              final onRemove = widget.onRemove;
              return UserPlaceTile(
                place: place,
                showTimestamp: widget.showTimestamp,
                onTap: () => widget.onPlaceTap(place),
                onRemove: onRemove == null ? null : () => onRemove(place),
                removeTooltip: widget.removeTooltip,
              );
            },
          ),
        ),
        PlacesPager(
          page: _page,
          pageCount: _pageCount,
          onPageSelected: _selectPage,
        ),
      ],
    );
  }
}

class _PlacesSkeleton extends StatelessWidget {
  const _PlacesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading places',
      container: true,
      child: ExcludeSemantics(
        child: DelayedSkeleton(
          child: AppSkeleton(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final place in _skeletonPlaces)
                  UserPlaceTile(place: place),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlacesEmpty extends StatelessWidget {
  const _PlacesEmpty({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: colors.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlacesError extends StatelessWidget {
  const _PlacesError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: colors.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
