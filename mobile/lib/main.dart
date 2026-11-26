import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/title/titles_page.dart';

void main() {
  runApp(const ProviderScope(child: TvTimeApp()));
}

class TvTimeApp extends StatelessWidget {
  const TvTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TV Time',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const TitlesPage(),
    );
  }
}
