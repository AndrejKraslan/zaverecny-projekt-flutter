import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/place.dart';

class PlacesException implements Exception {
  const PlacesException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PlacesService {
  PlacesService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const functionName = 'miesta-v-okoli';

  Future<List<Place>> fetchAround(LatLng center, {required int radius}) async {
    final Object? data;
    try {
      final response = await _client.functions
          .invoke(
            functionName,
            body: {
              'lat': center.latitude,
              'lon': center.longitude,
              'radius': radius,
            },
          )
          .timeout(const Duration(seconds: 60));
      data = response.data;
    } on TimeoutException {
      throw const PlacesException('Server s miestami neodpovedá. Skús to znova.');
    } on FunctionException catch (error) {
      debugPrint('Funkcia $functionName: ${error.status} ${error.details}');
      if (error.status == 404) {
        throw const PlacesException(
          'Funkcia miesta-v-okoli ešte nie je nasadená v Supabase.',
        );
      }
      throw const PlacesException(
        'Server s miestami (Geoapify) je teraz nedostupný.',
      );
    } catch (error) {
      debugPrint('Funkcia $functionName: $error');
      throw const PlacesException(
        'Miesta sa nepodarilo načítať. Skontroluj pripojenie na internet.',
      );
    }

    final places = data is Map ? data['places'] : null;
    if (places is! List) {
      throw const PlacesException('Server vrátil neplatnú odpoveď.');
    }
    return [
      for (final item in places)
        if (item is Map<String, dynamic>) Place.fromJson(item),
    ];
  }
}
