import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'map_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final isLoggedIn =
        context.select<AuthProvider, bool>((auth) => auth.isLoggedIn);
    return isLoggedIn ? const MapScreen() : const LoginScreen();
  }
}
