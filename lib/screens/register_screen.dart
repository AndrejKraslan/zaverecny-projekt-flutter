import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_errors.dart';
import '../utils/validators.dart';
import '../widgets/consent_checkbox.dart';
import '../widgets/loading_button.dart';
import '../widgets/password_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(text: widget.initialEmail);
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _locationConsent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final email = _emailController.text.trim();

    setState(() => _isLoading = true);
    try {
      final loggedIn = await auth.signUp(
        email: email,
        password: _passwordController.text,
        locationConsent: _locationConsent,
      );
      if (!mounted) return;

      if (loggedIn) {
        Navigator.of(context).pop();
        return;
      }

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.mark_email_read_outlined),
          title: const Text('Potvrď svoj e-mail'),
          content: Text(
            'Na adresu $email sme poslali odkaz na potvrdenie účtu. '
            'Po kliknutí naň sa môžeš prihlásiť.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Rozumiem'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(email);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Registrácia')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Vytvor si účet', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(
                        'Podľa tvojej polohy ti budeme odporúčať '
                        'zaujímavé miesta v okolí.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'E-mail',
                          prefixIcon: Icon(Icons.mail_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 16),
                      PasswordField(
                        controller: _passwordController,
                        helperText:
                            'Aspoň ${AppConfig.minPasswordLength} znakov',
                        validator: Validators.newPassword,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 16),
                      PasswordField(
                        controller: _confirmController,
                        label: 'Zopakuj heslo',
                        validator: Validators.confirmPassword(
                          () => _passwordController.text,
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 8),
                      ConsentCheckbox(
                        label: 'Súhlasím so spracovaním mojej polohy '
                            'na účely odporúčania miest.',
                        errorText:
                            'Bez súhlasu ti nevieme odporúčať miesta v okolí.',
                        onChanged: (value) => _locationConsent = value,
                      ),
                      const SizedBox(height: 16),
                      LoadingButton(
                        label: 'Vytvoriť účet',
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
