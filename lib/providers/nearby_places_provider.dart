import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../models/place.dart';
import '../models/user_location.dart';
import '../services/overpass_service.dart';
import '../services/places_service.dart';
import 'location_provider.dart';

enum PlacesSource {
  geoapify('Geoapify'),
  openStreetMap('OpenStreetMap (záloha)');

  const PlacesSource(this.label);

  final String label;
}

class NearbyPlacesProvider extends ChangeNotifier {
  NearbyPlacesProvider({
    required this._location,
    OverpassService? overpass,
    PlacesService? service,
  })  : _overpass = overpass ?? OverpassService(),
        _service = service ?? PlacesService() {
    _location.addListener(_onLocationChanged);
  }

  static const placesCount = 10;

  static const _searchRadius = 1500;

  static const _fallbackRadius = 1000;

  static const _cacheDuration = Duration(minutes: 10);
  static const _cacheSize = 20;

  final LocationProvider _location;
  final OverpassService _overpass;
  final PlacesService _service;
  final _cache = <String, _SearchResult>{};

  bool _active = false;
  bool _isLoading = false;
  String? _error;

  int _searchId = 0;

  String? _searchKey;

  List<Place> _candidates = const [];
  List<NearbyPlace> _places = const [];
  UserLocation? _sortedFor;
  LatLng? _searchCenter;
  DateTime? _searchedAt;
  PlacesSource? _source;

  List<NearbyPlace> get places => _places;
  bool get isLoading => _isLoading;
  String? get error => _error;

  LatLng? get searchCenter => _searchCenter;

  DateTime? get searchedAt => _searchedAt;

  PlacesSource? get source => _source;

  void activate() {
    _active = true;
    _onLocationChanged();
    unawaited(_location.refreshPosition());
  }

  void deactivate() {
    _active = false;
  }

  Future<void> refresh() async {
    _cache.clear();
    _searchId++;
    _searchKey = null;
    _clearResults();
    _isLoading = true;
    notifyListeners();

    await _location.refreshPosition();
    if (_searchKey != null) return;

    final current = _location.current;
    if (current != null) {
      await _search(current);
    } else {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _searchId++;
    _searchKey = null;
    _cache.clear();
    _clearResults();
    _isLoading = false;
    notifyListeners();
  }

  void _onLocationChanged() {
    if (!_active) return;
    final current = _location.current;
    if (current == null || identical(current, _sortedFor)) return;

    if (_keyFor(current.roundedLatLng) == _searchKey) {
      if (!_isLoading) _sortAround(current);
      return;
    }
    unawaited(_search(current));
  }

  Future<void> _search(UserLocation location) async {
    final searchId = ++_searchId;
    final center = location.roundedLatLng;
    final key = _keyFor(center);
    _searchKey = key;
    _clearResults();

    final cached = _cache[key];
    if (cached != null &&
        DateTime.now().difference(cached.searchedAt) < _cacheDuration) {
      _isLoading = false;
      _showResults(cached, center, location);
      return;
    }

    _isLoading = true;
    notifyListeners();

    _SearchResult? result;
    String? error;
    try {
      result = await _fetch(center);
      _remember(key, result);
    } catch (e) {
      debugPrint('Chyba pri načítaní miest: $e');
      error = e is PlacesException ? e.message : 'Miesta sa nepodarilo načítať.';
    }

    if (searchId != _searchId) return;

    _isLoading = false;
    if (result != null) {
      _showResults(result, center, _location.current ?? location);
    } else {
      _error = error;
      notifyListeners();
    }
  }

  Future<_SearchResult> _fetch(LatLng center) async {
    final geoapify = await _tryGeoapify(center);
    if (geoapify != null && geoapify.length >= placesCount) {
      return _SearchResult(geoapify, PlacesSource.geoapify, DateTime.now());
    }

    final overpass = await _tryOverpass(center);
    if (overpass != null &&
        (geoapify == null || overpass.length > geoapify.length)) {
      return _SearchResult(overpass, PlacesSource.openStreetMap, DateTime.now());
    }
    if (geoapify != null) {
      return _SearchResult(geoapify, PlacesSource.geoapify, DateTime.now());
    }
    throw const PlacesException(
      'Miesta sa teraz nepodarilo načítať – Geoapify ani OpenStreetMap '
      'neodpovedajú. Skús to o chvíľu.',
    );
  }

  Future<List<Place>?> _tryGeoapify(LatLng center) async {
    try {
      return await _service.fetchAround(center, radius: _searchRadius);
    } on PlacesException catch (error) {
      debugPrint('Geoapify: $error Skúšam zálohu (Overpass).');
      return null;
    }
  }

  Future<List<Place>?> _tryOverpass(LatLng center) async {
    try {
      return await _overpass.fetchAround(center, radius: _fallbackRadius);
    } on PlacesException catch (error) {
      debugPrint('Overpass: $error');
      return null;
    }
  }

  void _clearResults() {
    _candidates = const [];
    _places = const [];
    _sortedFor = null;
    _searchCenter = null;
    _searchedAt = null;
    _source = null;
    _error = null;
  }

  void _showResults(_SearchResult result, LatLng center, UserLocation location) {
    _candidates = result.places;
    _searchCenter = center;
    _searchedAt = result.searchedAt;
    _source = result.source;
    _sortAround(location);
  }

  void _sortAround(UserLocation location) {
    _sortedFor = location;
    _places = NearbyPlace.nearest(
      _candidates,
      location.latLng,
      count: placesCount,
    );
    notifyListeners();
  }

  void _remember(String key, _SearchResult result) {
    _cache.remove(key);
    _cache[key] = result;
    while (_cache.length > _cacheSize) {
      _cache.remove(_cache.keys.first);
    }
  }

  static String _keyFor(LatLng center) =>
      '${center.latitude.toStringAsFixed(3)},'
      '${center.longitude.toStringAsFixed(3)}';

  @override
  void dispose() {
    _location.removeListener(_onLocationChanged);
    super.dispose();
  }
}

class _SearchResult {
  const _SearchResult(this.places, this.source, this.searchedAt);

  final List<Place> places;
  final PlacesSource source;
  final DateTime searchedAt;
}
