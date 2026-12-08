library;

String formatDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  return '${local.day}. ${local.month}. ${local.year}, '
      '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

String formatTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}:'
      '${_twoDigits(local.second)}';
}

String formatCoordinates(double latitude, double longitude) =>
    '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';

String formatAccuracy(double meters) => '± ${meters.round()} m';

String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
