import 'package:material_ui/material_ui.dart';

import '../models/place.dart';
import '../utils/formatters.dart';

class PlaceListTile extends StatelessWidget {
  const PlaceListTile({
    super.key,
    required this.place,
    this.distance,
    this.isFavorite = false,
    this.onTap,
    this.onToggleFavorite,
  });

  final Place place;

  final double? distance;
  final bool isFavorite;

  final VoidCallback? onTap;

  final VoidCallback? onToggleFavorite;

  static const _foodValues = {
    'restaurant', 'cafe', 'bar', 'pub', 'fast_food', 'ice_cream', 'biergarten',
  };
  static const _educationValues = {
    'school', 'college', 'university', 'kindergarten', 'library',
  };
  static const _healthValues = {
    'pharmacy', 'hospital', 'clinic', 'doctors', 'dentist', 'veterinary',
  };
  static const _hotelValues = {
    'hotel', 'guest_house', 'hostel', 'apartment', 'motel', 'camp_site',
  };

  static IconData iconFor(Place place) {
    final value = place.categoryValue;
    switch (place.categoryKey) {
      case 'amenity':
        if (_foodValues.contains(value)) return Icons.restaurant_outlined;
        if (_educationValues.contains(value)) return Icons.school_outlined;
        if (_healthValues.contains(value)) return Icons.local_hospital_outlined;
        if (value == 'parking') return Icons.local_parking_outlined;
        if (value == 'place_of_worship') return Icons.church_outlined;
        if (value == 'fuel') return Icons.local_gas_station_outlined;
        if (value == 'post_office') return Icons.local_post_office_outlined;
        if (value == 'bus_station') return Icons.directions_bus_outlined;
        return Icons.storefront_outlined;
      case 'tourism':
        if (_hotelValues.contains(value)) return Icons.hotel_outlined;
        return Icons.museum_outlined;
      case 'historic':
        return Icons.account_balance_outlined;
      case 'shop':
        return Icons.shopping_bag_outlined;
      case 'leisure':
      case 'sport':
        return Icons.park_outlined;
      case 'office':
        return Icons.business_outlined;
      case 'healthcare':
      case 'emergency':
        return Icons.local_hospital_outlined;
      case 'craft':
        return Icons.handyman_outlined;
      case 'public_transport':
      case 'highway':
        return Icons.directions_bus_outlined;
      case 'railway':
        return Icons.train_outlined;
      case 'aeroway':
        return Icons.flight_outlined;
      case 'natural':
      case 'waterway':
        return Icons.forest_outlined;
      case 'building':
      case 'man_made':
      case 'landuse':
        return Icons.apartment_outlined;
      default:
        return Icons.place_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distance = this.distance;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        foregroundColor: theme.colorScheme.onSecondaryContainer,
        child: Icon(iconFor(place)),
      ),
      title: Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(place.categoryLabel),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (distance != null)
            Text(formatDistance(distance), style: theme.textTheme.labelLarge),
          if (onToggleFavorite != null)
            IconButton(
              tooltip: isFavorite
                  ? 'Odobrať z obľúbených'
                  : 'Pridať medzi obľúbené',
              icon: Icon(
                isFavorite ? Icons.star : Icons.star_border,
                color: isFavorite ? Colors.amber.shade700 : null,
              ),
              onPressed: onToggleFavorite,
            ),
        ],
      ),
      onTap: onTap,
    );
  }
}
