import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/place.dart';
import '../models/user_location.dart';
import '../providers/favorites_provider.dart';
import '../providers/location_provider.dart';
import '../widgets/location_info_card.dart';
import '../widgets/location_status_banner.dart';
import '../widgets/user_location_marker.dart';
import 'favorites_screen.dart';
import 'nearby_places_screen.dart';
import 'profile_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _userZoom = 16.0;

  final _mapController = MapController();
  late final LocationProvider _location;
  late final AppLifecycleListener _lifecycleListener;

  bool _mapReady = false;

  bool _followUser = true;
  UserLocation? _lastCentered;

  Place? _selectedPlace;

  @override
  void initState() {
    super.initState();
    _location = context.read<LocationProvider>();
    _location.addListener(_onLocationChanged);
    _lifecycleListener = AppLifecycleListener(
      onResume: _location.retryAfterResume,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_location.start());
    });
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _location.removeListener(_onLocationChanged);
    _location.stop();
    _mapController.dispose();
    super.dispose();
  }

  void _onLocationChanged() {
    final current = _location.current;
    if (!_mapReady || !_followUser || current == null) return;
    if (identical(current, _lastCentered)) return;
    _moveTo(current);
  }

  void _moveTo(UserLocation location) {
    _lastCentered = location;
    _mapController.move(
      location.latLng,
      math.max(_mapController.camera.zoom, _userZoom),
    );
  }

  void _centerOnUser() {
    final current = _location.current;
    if (current == null) {
      unawaited(_location.start());
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Zisťujem tvoju polohu…')),
        );
      return;
    }
    if (!_mapReady) return;
    setState(() => _followUser = true);
    _moveTo(current);
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
    );
  }

  Future<void> _openPlaces(Widget screen) async {
    final place = await Navigator.of(context).push<Place>(
      MaterialPageRoute(builder: (_) => screen),
    );
    if (!mounted) return;
    if (place == null || !_mapReady) return;

    setState(() {
      _selectedPlace = place;
      _followUser = false;
    });
    _mapController.move(place.latLng, 17.0);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${place.name} – ${place.categoryLabel}')),
      );
  }

  Widget? _statusBanner(LocationProvider location) {
    return switch (location.status) {
      LocationStatus.serviceDisabled => LocationStatusBanner(
          icon: Icons.location_disabled,
          message: 'Poloha v telefóne je vypnutá.',
          actionLabel: 'Zapnúť',
          onAction: location.openLocationSettings,
        ),
      LocationStatus.permissionDenied => LocationStatusBanner(
          icon: Icons.location_off_outlined,
          message: 'Aplikácia nemá prístup k tvojej polohe.',
          actionLabel: 'Povoliť',
          onAction: location.start,
        ),
      LocationStatus.permissionDeniedForever => LocationStatusBanner(
          icon: Icons.location_off_outlined,
          message: 'Prístup k polohe je zakázaný. '
              'Povoľ ho v nastaveniach aplikácie.',
          actionLabel: 'Nastavenia',
          onAction: location.openAppSettings,
        ),
      LocationStatus.error => LocationStatusBanner(
          icon: Icons.error_outline,
          message: 'Polohu sa nepodarilo zistiť.',
          actionLabel: 'Skúsiť znova',
          onAction: location.start,
        ),
      LocationStatus.idle ||
      LocationStatus.loading ||
      LocationStatus.ready =>
        null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final current = location.current;
    final shown = location.lastKnown;
    final banner = _statusBanner(location);
    final colors = Theme.of(context).colorScheme;
    final selectedPlace = _selectedPlace;
    final favorites = context.watch<FavoritesProvider>().favorites;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            tooltip: 'Obľúbené miesta',
            icon: const Icon(Icons.star_outline),
            onPressed: () => _openPlaces(const FavoritesScreen()),
          ),
          IconButton(
            tooltip: 'Profil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: _openProfile,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: shown?.latLng ?? AppConfig.defaultCenter,
                    initialZoom: shown == null ? 13.0 : _userZoom,
                    minZoom: 3.0,
                    maxZoom: 19.0,
                    onMapReady: () {
                      _mapReady = true;
                      _onLocationChanged();
                    },
                    onPositionChanged: (_, hasGesture) {
                      if (hasGesture && _followUser) {
                        setState(() => _followUser = false);
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: AppConfig.osmTileUrl,
                      userAgentPackageName: AppConfig.packageName,
                    ),
                    if (current != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: current.latLng,
                            radius: current.accuracy,
                            useRadiusInMeter: true,
                            color: colors.primary.withValues(alpha: 0.12),
                            borderColor: colors.primary.withValues(alpha: 0.5),
                            borderStrokeWidth: 1.0,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        for (final favorite in favorites)
                          Marker(
                            point: favorite.latLng,
                            width: 30,
                            height: 30,
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.star,
                                color: Colors.amber.shade700,
                                size: 22,
                              ),
                            ),
                          ),
                        if (selectedPlace != null)
                          Marker(
                            point: selectedPlace.latLng,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_pin,
                              color: Colors.redAccent,
                              size: 40,
                            ),
                          ),
                        if (shown != null)
                          Marker(
                            point: shown.latLng,
                            width: 26,
                            height: 26,
                            child: UserLocationMarker(isLive: current != null),
                          ),
                      ],
                    ),
                    ExpandableAttributionLayer(
                      alignment: Alignment.bottomLeft,
                      expandedBuilder: (context) =>
                          const Text('© prispievatelia OpenStreetMap'),
                    ),
                  ],
                ),
                if (banner != null)
                  Positioned(top: 12, left: 12, right: 12, child: banner),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton(
                    tooltip: 'Moja poloha',
                    onPressed: _centerOnUser,
                    child: Icon(
                      _followUser ? Icons.my_location : Icons.location_searching,
                    ),
                  ),
                ),
              ],
            ),
          ),
          LocationInfoCard(
            location: current,
            isSearching: location.status == LocationStatus.loading,
            onShowNearby: () => _openPlaces(const NearbyPlacesScreen()),
          ),
        ],
      ),
    );
  }
}
