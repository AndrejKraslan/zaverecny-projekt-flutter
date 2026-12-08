import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'providers/auth_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/location_provider.dart';
import 'providers/nearby_places_provider.dart';
import 'screens/auth_gate.dart';
import 'services/app_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.isSupabaseConfigured) {
    runApp(const MissingConfigApp());
    return;
  }

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );

  final storage = AppStorage();
  final lastLocation = await storage.loadLastLocation();

  runApp(
    MultiProvider(
      providers: [
        Provider<AppStorage>.value(value: storage),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(Supabase.instance.client),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              LocationProvider(storage: storage, lastKnown: lastLocation),
        ),
        ChangeNotifierProvider(
          create: (context) => FavoritesProvider(
            auth: context.read<AuthProvider>(),
            storage: storage,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => NearbyPlacesProvider(
            location: context.read<LocationProvider>(),
          ),
        ),
      ],
      child: const PoiApp(),
    ),
  );
}

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00796B)),
);

class PoiApp extends StatelessWidget {
  const PoiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const AuthGate(),
    );
  }
}

class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Chýba kľúč Supabase.\n\n'
                'Doplň Publishable key do súboru lib/config.dart '
                '(Supabase → Settings → API Keys) a aplikáciu spusti znova.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
