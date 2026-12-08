class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    this.createdAt,
    this.locationConsentAt,
  });

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    required String email,
  }) {
    return UserProfile(
      id: json['id'] as String,
      email: email,
      createdAt: _parseDate(json['vytvoreny']),
      locationConsentAt: _parseDate(json['suhlas_poloha']),
    );
  }

  final String id;
  final String email;

  final DateTime? createdAt;

  final DateTime? locationConsentAt;

  bool get hasLocationConsent => locationConsentAt != null;

  static DateTime? _parseDate(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
