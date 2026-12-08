import '../config.dart';

class Validators {
  Validators._();

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Zadaj e-mail.';
    if (!_emailPattern.hasMatch(email)) return 'Zadaj platný e-mail.';
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Zadaj heslo.';
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Zadaj heslo.';
    if (value.length < AppConfig.minPasswordLength) {
      return 'Heslo musí mať aspoň ${AppConfig.minPasswordLength} znakov.';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(
    String Function() password,
  ) {
    return (value) {
      if (value == null || value.isEmpty) return 'Zopakuj heslo.';
      if (value != password()) return 'Heslá sa nezhodujú.';
      return null;
    };
  }
}
