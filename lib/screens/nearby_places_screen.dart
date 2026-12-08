import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/place.dart';
import '../providers/favorites_provider.dart';
import '../providers/location_provider.dart';
import '../providers/nearby_places_provider.dart';
import '../utils/formatters.dart';
import '../widgets/place_list_tile.dart';
import 'favorites_screen.dart';

class NearbyPlacesScreen extends StatefulWidget {
  const NearbyPlacesScreen({super.key});

  @override
  State<NearbyPlacesScreen> createState() => _NearbyPlacesScreenState();
}

class _NearbyPlacesScreenState extends State<NearbyPlacesScreen> {
  late final NearbyPlacesProvider _nearby;

  @override
  void initState() {
    super.initState();
    _nearby = context.read<NearbyPlacesProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nearby.activate();
    });
  }

  @override
  void dispose() {
    _nearby.deactivate();
    super.dispose();
  }

  void _selectPlace(Place place) {
    Navigator.of(context).pop(place);
  }

  Future<void> _toggleFavorite(Place place) async {
    final favorites = context.read<FavoritesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final wasFavorite = favorites.isFavorite(place);
    await favorites.toggle(place);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasFavorite
                ? '${place.name} – odstránené z obľúbených'
                : '${place.name} – pridané medzi obľúbené',
          ),
        ),
      );
  }

  Future<void> _openFavorites() async {
    final place = await Navigator.of(context).push<Place>(
      MaterialPageRoute(builder: (_) => const FavoritesScreen()),
    );
    if (!mounted) return;
    if (place != null) _selectPlace(place);
  }

  @override
  Widget build(BuildContext context) {
    final nearby = context.watch<NearbyPlacesProvider>();
    final hasLocation =
        context.select<LocationProvider, bool>((l) => l.current != null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Miesta v okolí'),
        actions: [
          IconButton(
            tooltip: 'Obľúbené miesta',
            icon: const Icon(Icons.star_outline),
            onPressed: _openFavorites,
          ),
          IconButton(
            tooltip: 'Obnoviť',
            icon: const Icon(Icons.refresh),
            onPressed: nearby.isLoading || !hasLocation ? null : nearby.refresh,
          ),
        ],
      ),
      body: _buildBody(nearby, hasLocation),
    );
  }

  Widget _buildBody(NearbyPlacesProvider nearby, bool hasLocation) {
    final theme = Theme.of(context);
    final places = nearby.places;
    final favorites = context.watch<FavoritesProvider>();
    final error = nearby.error;
    final searchedAt = nearby.searchedAt;
    final searchCenter = nearby.searchCenter;
    final source = nearby.source;

    if (!hasLocation) {
      return const _Message(
        icon: Icons.location_searching,
        text: 'Čakám na tvoju polohu…',
        showProgress: true,
      );
    }
    if (places.isEmpty && nearby.isLoading) {
      return const _Message(
        icon: Icons.travel_explore,
        text: 'Hľadám miesta v okolí…',
        showProgress: true,
      );
    }
    if (places.isEmpty && error != null) {
      return _Message(
        icon: Icons.cloud_off_outlined,
        text: error,
        actionLabel: 'Skúsiť znova',
        onAction: nearby.refresh,
      );
    }
    if (places.isEmpty) {
      return const _Message(
        icon: Icons.search_off,
        text: 'V okolí sme nenašli žiadne miesta.',
      );
    }

    return Column(
      children: [
        if (nearby.isLoading) const LinearProgressIndicator(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${places.length} najbližších miest',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (searchedAt != null)
                Text(
                  'Vyhľadané ${formatTime(searchedAt)}',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
        if (searchCenter != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Okolie bodu ${searchCenter.latitude.toStringAsFixed(3)}, '
                '${searchCenter.longitude.toStringAsFixed(3)}'
                '${source != null ? ' · zdroj: ${source.label}' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: places.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = places[index];
              return PlaceListTile(
                place: item.place,
                distance: item.distance,
                isFavorite: favorites.isFavorite(item.place),
                onTap: () => _selectPlace(item.place),
                onToggleFavorite: () => _toggleFavorite(item.place),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              source == PlacesSource.geoapify
                  ? 'Údaje © prispievatelia OpenStreetMap · Powered by Geoapify'
                  : 'Údaje © prispievatelia OpenStreetMap',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    this.showProgress = false,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final bool showProgress;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actionLabel = this.actionLabel;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
            if (showProgress) ...[
              const SizedBox(height: 16),
              const CircularProgressIndicator(),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }
}
