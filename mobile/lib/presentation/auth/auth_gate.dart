import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/session_controller.dart';
import '../../core/providers.dart';
import '../title/titles_page.dart';
import 'auth_page.dart';

/// Chooses the screen from the session state, so widgets never check login themselves.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(sessionControllerProvider)) {
      AuthStatus.unknown => const Scaffold(body: Center(child: CircularProgressIndicator())),
      AuthStatus.signedOut => const AuthPage(),
      AuthStatus.signedIn => const TitlesPage(),
    };
  }
}
