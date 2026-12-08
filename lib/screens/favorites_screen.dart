import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/place.dart';
import '../models/user_location.dart';
import '../providers/favorites_provider.dart';
import '../providers/location_provider.dart';
import '../utils/geo.dart';
import '../widgets/place_list_tile.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  Future<void> _remove(BuildContext context, Place place) async {
    final favorites = context.read<FavoritesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final index = await favorites.remove(place);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${place.name} – odstránené z obľúbených'),
          action: SnackBarAction(
            label: 'Späť',
            onPressed: () => favorites.add(place, index: index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final current =
        context.select<LocationProvider, UserLocation?>((l) => l.current);
    final theme = Theme.of(context);
    final places = favorites.favorites;

    final Widget body;
    if (!favorites.isLoaded) {
      body = const Center(child: CircularProgressIndicator());
    } else if (places.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_border, size: 56, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              const Text(
                'Zatiaľ nemáš obľúbené miesta.\n'
                'Pridáš ich hviezdičkou v zozname Miesta v okolí.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    } else {
      body = ListView.separated(
        itemCount: places.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final place = places[index];
          return Dismissible(
            key: ValueKey(place.id),
            direction: DismissDirection.endToStart,
            background: Container(
              color: theme.colorScheme.errorContainer,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Icon(
                Icons.delete_outline,
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
            onDismissed: (_) => _remove(context, place),
            child: PlaceListTile(
              place: place,
              distance: current == null
                  ? null
                  : distanceInMeters(
                      current.latitude,
                      current.longitude,
                      place.latitude,
                      place.longitude,
                    ),
              isFavorite: true,
              onTap: () => Navigator.of(context).pop(place),
              onToggleFavorite: () => _remove(context, place),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Obľúbené miesta (${places.length})')),
      body: body,
    );
  }
}
