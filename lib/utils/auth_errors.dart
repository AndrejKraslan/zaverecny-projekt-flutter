import 'package:supabase_flutter/supabase_flutter.dart';

String authErrorMessage(Object error) {
  if (error is AuthRetryableFetchException) {
    return 'Nepodarilo sa spojiť so serverom. Skontroluj pripojenie na internet.';
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'Nesprávny e-mail alebo heslo.';
      case 'email_not_confirmed':
        return 'E-mail ešte nie je potvrdený. Klikni na odkaz v e-maile od nás.';
      case 'user_already_exists':
      case 'email_exists':
        return 'Účet s týmto e-mailom už existuje.';
      case 'weak_password':
        return 'Heslo je príliš slabé. Zvoľ dlhšie heslo.';
      case 'email_address_invalid':
        return 'Túto e-mailovú adresu nie je možné použiť.';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Príliš veľa pokusov. Skús to znova o chvíľu.';
      case 'signup_disabled':
      case 'email_provider_disabled':
        return 'Registrácia e-mailom je na serveri vypnutá.';
    }
    return error.message;
  }
  return 'Nastala neočakávaná chyba. Skús to znova.';
}
