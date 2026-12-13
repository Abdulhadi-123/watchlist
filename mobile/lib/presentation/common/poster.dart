import 'package:material_ui/material_ui.dart';

/// A poster at the 2:3 ratio TMDB uses, with a placeholder for titles without one or when the image fails to load.
class Poster extends StatelessWidget {
  const Poster({super.key, required this.url, this.width = 36});

  final String? url;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.5;
    final placeholder = Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(Icons.movie_outlined, size: width / 2),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: url == null
          ? placeholder
          : Image.network(
              url!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
