import 'package:latlong2/latlong.dart';

class AppConfig {
  AppConfig._();

  static const appName = 'Kam ďalej';

  static const packageName = 'sk.ukf.poi_app';

  static const supabaseUrl = 'https://nugeskehoxptyplzampw.supabase.co';

  static const supabasePublishableKey =
      'sb_publishable_urb77wnhkaVqz0OE97AZqg__tWq9jrG';

  static bool get isSupabaseConfigured =>
      !supabasePublishableKey.startsWith('VLOZ_SEM');

  static const osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static const defaultCenter = LatLng(48.3069, 18.0864);

  static const minPasswordLength = 8;
}
