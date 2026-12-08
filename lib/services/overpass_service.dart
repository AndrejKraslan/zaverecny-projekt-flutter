import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/place.dart';
import 'places_service.dart';

class OverpassService {
  OverpassService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const servers = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  static const userAgent = 'sk.ukf.poi_app/0.5 (diplomova praca, UKF Nitra)';

  static const _timeout = Duration(seconds: 20);

  static String query(LatLng center, int radius) =>
      '[out:json][timeout:15];'
      'nwr["name"](around:$radius,${center.latitude},${center.longitude});'
      'out center;';

  Future<List<Place>> fetchAround(LatLng center, {required int radius}) async {
    for (final server in servers) {
      try {
        return await _fetch(server, center, radius);
      } catch (error) {
        debugPrint('Overpass $server: $error');
      }
    }
    throw const PlacesException('OpenStreetMap (Overpass) teraz neodpovedá.');
  }

  Future<List<Place>> _fetch(String server, LatLng center, int radius) async {
    final uri = Uri.parse(server).replace(
      queryParameters: {'data': query(center, radius)},
    );
    final response = await _client
        .get(uri, headers: {'User-Agent': userAgent})
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw FormatException('HTTP ${response.statusCode}');
    }

    final Object? json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map<String, dynamic>) {
      throw const FormatException('neplatná odpoveď');
    }
    final error = json['error'];
    if (error is String) throw FormatException(error);
    final elements = json['elements'];
    if (elements is! List) throw const FormatException('v odpovedi chýbajú prvky');
    final remark = json['remark'];
    if (remark is String && elements.isEmpty) throw FormatException(remark);

    return elements
        .whereType<Map<String, dynamic>>()
        .map(Place.fromOverpass)
        .whereType<Place>()
        .toList();
  }
}
