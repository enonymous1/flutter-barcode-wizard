import 'package:material_ui/material_ui.dart';

import '../controllers/auth_controller.dart';

/// Sign in / register / forgot password. Only reachable when
/// Firebase is configured; in local mode there is no account UI
/// at all.
class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirmation = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onAuthChanged);
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (widget.controller.user != null && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _syncFields() {
    widget.controller
      ..email = _email.text.trim()
      ..password = _password.text
      ..passwordConfirmation = _confirmation.text;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final auth = widget.controller;
          final registering = auth.mode == AuthMode.register;
          return Scrollbar(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: <Widget>[
                SegmentedButton<AuthMode>(
                  segments: const <ButtonSegment<AuthMode>>[
                    ButtonSegment<AuthMode>(
                      value: AuthMode.signIn,
                      label: Text('Sign In'),
                    ),
                    ButtonSegment<AuthMode>(
                      value: AuthMode.register,
                      label: Text('Register'),
                    ),
                  ],
                  selected: <AuthMode>{auth.mode},
                  onSelectionChanged: (selection) {
                    auth.setMode(selection.first);
                  },
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _email,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const <String>[AutofillHints.email],
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _password,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                  autofillHints: const <String>[AutofillHints.password],
                  textInputAction: registering
                      ? TextInputAction.next
                      : TextInputAction.done,
                ),
                if (registering) ...<Widget>[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _confirmation,
                    decoration: const InputDecoration(
                      labelText: 'Confirm password',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                  ),
                ],
                if (auth.message != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(
                    auth.message!,
                    style: TextStyle(
                      color: auth.message == 'Password reset email sent.'
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: auth.isBusy
                      ? null
                      : () {
                          _syncFields();
                          auth.submit();
                        },
                  child: auth.isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(registering ? 'Register' : 'Sign In'),
                ),
                if (!registering) ...<Widget>[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: auth.isBusy
                        ? null
                        : () {
                            _syncFields();
                            auth.sendPasswordReset();
                          },
                    child: const Text('Forgot password?'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
