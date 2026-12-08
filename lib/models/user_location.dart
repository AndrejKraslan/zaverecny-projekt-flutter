import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class UserLocation {
  const UserLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.timestamp,
  });

  factory UserLocation.fromPosition(Position position) {
    return UserLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      timestamp: position.timestamp,
    );
  }

  factory UserLocation.fromJson(Map<String, dynamic> json) {
    return UserLocation(
      latitude: (json['lat'] as num).toDouble(),
      longitude: (json['lon'] as num).toDouble(),
      accuracy: (json['presnost'] as num).toDouble(),
      timestamp: DateTime.parse(json['cas'] as String),
    );
  }

  final double latitude;
  final double longitude;

  final double accuracy;

  final DateTime timestamp;

  LatLng get latLng => LatLng(latitude, longitude);

  LatLng get roundedLatLng => LatLng(_round3(latitude), _round3(longitude));

  Map<String, dynamic> toJson() => {
        'lat': latitude,
        'lon': longitude,
        'presnost': accuracy,
        'cas': timestamp.toIso8601String(),
      };

  static double _round3(double value) => (value * 1000).round() / 1000;
}
