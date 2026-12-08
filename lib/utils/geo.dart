import 'dart:math' as math;

const _earthRadius = 6371000.0;

double distanceInMeters(
  double latitude1,
  double longitude1,
  double latitude2,
  double longitude2,
) {
  final dLat = _toRadians(latitude2 - latitude1);
  final dLon = _toRadians(longitude2 - longitude1);
  final sinLat = math.sin(dLat / 2);
  final sinLon = math.sin(dLon / 2);
  final a = sinLat * sinLat +
      math.cos(_toRadians(latitude1)) *
          math.cos(_toRadians(latitude2)) *
          sinLon *
          sinLon;
  return 2 * _earthRadius * math.asin(math.sqrt(a));
}

double _toRadians(double degrees) => degrees * math.pi / 180;
