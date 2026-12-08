import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/user_location.dart';
import '../services/app_storage.dart';

enum LocationStatus {
  idle,

  loading,

  ready,

  serviceDisabled,

  permissionDenied,

  permissionDeniedForever,

  error,
}

class LocationProvider extends ChangeNotifier {
  LocationProvider({required this._storage, UserLocation? lastKnown})
      : _savedLocation = lastKnown;

  static const _settings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10,
  );

  final AppStorage _storage;
  StreamSubscription<Position>? _subscription;

  bool _active = false;

  bool _starting = false;

  LocationStatus _status = LocationStatus.idle;
  UserLocation? _current;
  UserLocation? _savedLocation;

  LocationStatus get status => _status;

  UserLocation? get current => _current;

  UserLocation? get lastKnown => _current ?? _savedLocation;

  Future<void> start() async {
    _active = true;
    if (_starting || _subscription != null) return;
    _starting = true;
    _setStatus(LocationStatus.loading);

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setStatus(LocationStatus.serviceDisabled);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _setStatus(LocationStatus.permissionDeniedForever);
        return;
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        _setStatus(LocationStatus.permissionDenied);
        return;
      }

      if (!_active) return;

      _subscription = Geolocator.getPositionStream(locationSettings: _settings)
          .listen(_onPosition, onError: _onStreamError);
    } catch (error) {
      debugPrint('Chyba pri zisťovaní polohy: $error');
      _setStatus(LocationStatus.error);
    } finally {
      _starting = false;
    }
  }

  void stop() {
    _active = false;
    _subscription?.cancel();
    _subscription = null;
    _status = LocationStatus.idle;
  }

  void retryAfterResume() {
    final shouldRetry = _status == LocationStatus.serviceDisabled ||
        _status == LocationStatus.permissionDeniedForever ||
        _status == LocationStatus.error;
    if (_active && shouldRetry) {
      unawaited(start());
    }
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<UserLocation?> refreshPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _onPosition(position);
      return _current;
    } catch (error) {
      debugPrint('Novú polohu sa nepodarilo zistiť: $error');
      return null;
    }
  }

  Future<void> reset() async {
    stop();
    _current = null;
    _savedLocation = null;
    notifyListeners();
    await _storage.clearLastLocation();
  }

  void _onPosition(Position position) {
    final location = UserLocation.fromPosition(position);
    _current = location;
    _savedLocation = location;
    _status = LocationStatus.ready;
    notifyListeners();
    unawaited(_storage.saveLastLocation(location));
  }

  void _onStreamError(Object error) {
    _subscription?.cancel();
    _subscription = null;
    if (error is LocationServiceDisabledException) {
      _setStatus(LocationStatus.serviceDisabled);
    } else if (error is PermissionDeniedException) {
      _setStatus(LocationStatus.permissionDenied);
    } else {
      debugPrint('Chyba pri sledovaní polohy: $error');
      _setStatus(LocationStatus.error);
    }
  }

  void _setStatus(LocationStatus status) {
    if (_status == status) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
