import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/place.dart';
import '../models/user_location.dart';

class AppStorage {
  AppStorage({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  static const _lastLocationKey = 'posledna_poloha';
  static const _rememberedEmailKey = 'zapamatany_email';

  Future<UserLocation?> loadLastLocation() async {
    final raw = await _preferences.getString(_lastLocationKey);
    if (raw == null) return null;
    try {
      return UserLocation.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> saveLastLocation(UserLocation location) =>
      _preferences.setString(_lastLocationKey, jsonEncode(location.toJson()));

  Future<void> clearLastLocation() => _preferences.remove(_lastLocationKey);

  Future<String?> loadRememberedEmail() =>
      _preferences.getString(_rememberedEmailKey);

  Future<void> saveRememberedEmail(String email) =>
      _preferences.setString(_rememberedEmailKey, email);

  Future<void> clearRememberedEmail() =>
      _preferences.remove(_rememberedEmailKey);

  static String _favoritesKey(String userId) => 'oblubene_$userId';

  Future<List<Place>> loadFavorites(String userId) async {
    final raw = await _preferences.getString(_favoritesKey(userId));
    if (raw == null) return [];
    try {
      final items = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in items) Place.fromJson(item as Map<String, dynamic>),
      ];
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveFavorites(String userId, List<Place> places) =>
      _preferences.setString(
        _favoritesKey(userId),
        jsonEncode([for (final place in places) place.toJson()]),
      );
}
