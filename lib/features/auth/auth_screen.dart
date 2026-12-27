import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers.dart';
import '../../services/auth_service.dart';

/// "Create account" keeps the current library. "Log in" opens an existing account.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.startOnLogin = false});
  final bool startOnLogin;
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _login = widget.startOnLogin;
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(authServiceProvider);
    try {
      if (_login) {
        await auth.signIn(_email.text, _password.text);
      } else {
        await auth.createAccount(_email.text, _password.text);
        final uid = auth.user?.uid;
        if (uid != null) {
          final name = _email.text.split('@').first;
          await ref.read(repoProvider).updateProfile(uid, {'displayName': name});
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AuthService.message(e);
        });
      }
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Type your e-mail above first.');
      return;
    }
    try {
      await ref.read(authServiceProvider).sendPasswordReset(email);
      if (mounted) setState(() => _error = 'We sent a link to $email to reset your password.');
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_login ? 'Log in' : 'Create account')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!_login)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text('Your library stays exactly as it is. An account lets you open it on other devices.'),
              ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'E-mail', border: OutlineInputBorder()),
              validator: (v) => (v == null || !v.contains('@') || !v.contains('.')) ? 'Enter a valid e-mail' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _hide,
              autofillHints: [_login ? AutofillHints.password : AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: 'Password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                  tooltip: _hide ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_login ? 'Log in' : 'Create account'),
            ),
            if (_login) TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
            TextButton(
              onPressed: () => setState(() {
                _login = !_login;
                _error = null;
              }),
              child: Text(_login ? 'New here? Create an account' : 'Already have an account? Log in'),
            ),
          ],
        ),
      ),
    );
  }
}
