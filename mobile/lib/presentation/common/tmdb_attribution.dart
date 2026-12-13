import 'package:material_ui/material_ui.dart';

/// TMDB's API terms require this notice wherever its data is shown.
class TmdbAttribution extends StatelessWidget {
  const TmdbAttribution({super.key});

  static const text = 'This product uses the TMDB API but is not endorsed or certified by TMDB.';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
