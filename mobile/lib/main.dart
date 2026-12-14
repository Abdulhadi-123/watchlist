import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/auth/auth_gate.dart';
import 'presentation/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: TvTimeApp()));
}

class TvTimeApp extends StatelessWidget {
  const TvTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TV Time',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AuthGate(),
    );
  }
}
