import 'package:material_ui/material_ui.dart';

import '../models/user_location.dart';
import '../utils/formatters.dart';

class LocationInfoCard extends StatelessWidget {
  const LocationInfoCard({
    super.key,
    required this.location,
    required this.isSearching,
    this.onShowNearby,
  });

  final UserLocation? location;
  final bool isSearching;

  final VoidCallback? onShowNearby;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final location = this.location;

    final String description;
    if (location != null) {
      description = formatCoordinates(location.latitude, location.longitude);
    } else if (isSearching) {
      description = 'Zisťujem polohu…';
    } else {
      description = 'Poloha zatiaľ nie je známa';
    }

    final positionRow = Row(
      children: [
        CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          child: const Icon(Icons.person_pin_circle_outlined),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tvoja poloha', style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(description, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
        if (location != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatAccuracy(location.accuracy),
                style: theme.textTheme.labelLarge,
              ),
              Text(
                formatTime(location.timestamp),
                style: theme.textTheme.bodySmall,
              ),
            ],
          )
        else if (isSearching)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    );

    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              positionRow,
              if (onShowNearby != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: onShowNearby,
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Miesta v okolí'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
