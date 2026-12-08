import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/location_provider.dart';
import '../providers/nearby_places_provider.dart';
import '../utils/formatters.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Future<UserProfile> _profileFuture;
  bool _isSigningOut = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = context.read<AuthProvider>().loadProfile();
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Odhlásiť sa?'),
        content: const Text(
          'Zo zariadenia sa vymaže aj tvoja posledná uložená poloha.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Zrušiť'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Odhlásiť'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    final location = context.read<LocationProvider>();
    final nearby = context.read<NearbyPlacesProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isSigningOut = true);
    try {
      nearby.clear();
      await location.reset();
      await auth.signOut();
      navigator.pop();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Odhlásenie sa nepodarilo: $error')),
      );
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthProvider>().user;
    final lastKnown = context.watch<LocationProvider>().lastKnown;
    final favoritesCount = context.watch<FavoritesProvider>().count;
    final email = user?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting;
          final profile = snapshot.data;
          final createdAt = profile?.createdAt ??
              DateTime.tryParse(user?.createdAt ?? '');

          String consentText() {
            if (isLoading) return 'Načítavam…';
            if (snapshot.hasError) return '–';
            final consentAt = profile?.locationConsentAt;
            return consentAt == null ? 'Neudelený' : formatDateTime(consentAt);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 36,
                  child: Text(
                    email.isEmpty ? '?' : email[0].toUpperCase(),
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                email,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.event_outlined),
                      title: const Text('Účet vytvorený'),
                      subtitle: Text(
                        createdAt == null ? '–' : formatDateTime(createdAt),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.verified_user_outlined),
                      title: const Text('Súhlas so spracovaním polohy'),
                      subtitle: Text(consentText()),
                    ),
                    ListTile(
                      leading: const Icon(Icons.star_outline),
                      title: const Text('Obľúbené miesta'),
                      subtitle: Text('$favoritesCount'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: const Text('Posledná známa poloha'),
                      subtitle: Text(
                        lastKnown == null
                            ? 'Zatiaľ neznáma'
                            : '${formatCoordinates(lastKnown.latitude, lastKnown.longitude)}'
                                ' (${formatAccuracy(lastKnown.accuracy)})',
                      ),
                    ),
                  ],
                ),
              ),
              if (snapshot.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Údaje profilu sa nepodarilo načítať zo servera.',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 24),
              FilledButton.tonalIcon(
                onPressed: _isSigningOut ? null : _signOut,
                icon: const Icon(Icons.logout),
                label: const Text('Odhlásiť sa'),
              ),
            ],
          );
        },
      ),
    );
  }
}
