import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/auth/auth_exception.dart';
import '../theme/app_tokens.dart';
import '../theme/tv_colors.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  bool _isRegistering = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = ref.read(sessionControllerProvider.notifier);
    try {
      if (_isRegistering) {
        await session.register(email: _email.text, password: _password.text, displayName: _displayName.text);
      } else {
        await session.signIn(email: _email.text, password: _password.text);
      }
      // On success the AuthGate replaces this page, so there is no state to reset here.
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reach the server. Check that the backend is running.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: DecoratedBox(
        // A soft yellow glow from the top: the only decoration on an otherwise plain dark screen.
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -1.1),
            radius: 0.9,
            colors: [AppColors.accent.withValues(alpha: 0.14), AppColors.background],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.live_tv_rounded, size: 56, color: AppColors.accent),
                  const SizedBox(height: AppSpacing.md),
                  Text('TV Time', textAlign: TextAlign.center, style: textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Track every show and movie you watch.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(color: context.tvColors.mutedText),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: _form(textTheme),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(TextTheme textTheme) {
    const gap = SizedBox(height: AppSpacing.md);
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_isRegistering ? 'Create your account' : 'Welcome back', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),
          if (_isRegistering) ...[
            TextFormField(
              controller: _displayName,
              decoration: const InputDecoration(labelText: 'Display name', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a display name' : null,
            ),
            gap,
          ],
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
            validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          gap,
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              helperText: _isRegistering ? 'At least 8 characters' : null,
            ),
            validator: (v) => (_isRegistering && (v == null || v.length < 8))
                ? 'Use at least 8 characters'
                : (v == null || v.isEmpty ? 'Enter your password' : null),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_isRegistering ? 'Create account' : 'Sign in'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _isRegistering = !_isRegistering;
                      _error = null;
                    }),
            child: Text(_isRegistering ? 'I already have an account' : 'Create an account'),
          ),
        ],
      ),
    );
  }
}
