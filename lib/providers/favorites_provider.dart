import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/place.dart';
import '../services/app_storage.dart';
import 'auth_provider.dart';

class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider({required this._auth, required this._storage}) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthProvider _auth;
  final AppStorage _storage;

  String? _userId;
  List<Place> _favorites = const [];
  bool _isLoaded = false;

  List<Place> get favorites => List.unmodifiable(_favorites);
  bool get isLoaded => _isLoaded;
  int get count => _favorites.length;

  bool isFavorite(Place place) => _favorites.any((p) => p.id == place.id);

  Future<void> toggle(Place place) async {
    if (isFavorite(place)) {
      await remove(place);
    } else {
      await add(place);
    }
  }

  Future<void> add(Place place, {int? index}) async {
    if (_userId == null || isFavorite(place)) return;
    final list = [..._favorites];
    final position =
        (index == null || index < 0 || index > list.length) ? list.length : index;
    list.insert(position, place);
    _favorites = list;
    notifyListeners();
    await _save();
  }

  Future<int> remove(Place place) async {
    final index = _favorites.indexWhere((p) => p.id == place.id);
    if (index < 0) return -1;
    _favorites = [..._favorites]..removeAt(index);
    notifyListeners();
    await _save();
    return index;
  }

  void _onAuthChanged() {
    final userId = _auth.user?.id;
    if (userId == _userId) return;
    _userId = userId;
    _favorites = const [];
    _isLoaded = false;
    notifyListeners();
    if (userId != null) unawaited(_load(userId));
  }

  Future<void> _load(String userId) async {
    final loaded = await _storage.loadFavorites(userId);
    if (userId != _userId) return;
    _favorites = loaded;
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final userId = _userId;
    if (userId != null) await _storage.saveFavorites(userId, _favorites);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
