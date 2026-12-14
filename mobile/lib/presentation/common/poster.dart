import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../theme/tv_colors.dart';

/// A TMDB poster with a placeholder for titles without one or when the image fails to load.
/// With a [width] it has TMDB's 2:3 ratio; without one it fills its parent (as in grid cards).
class Poster extends StatelessWidget {
  const Poster({super.key, required this.url, this.width});

  final String? url;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final height = width == null ? null : width! * 1.5;
    final placeholder = Container(
      width: width,
      height: height,
      color: context.tvColors.posterPlaceholder,
      alignment: Alignment.center,
      child: Icon(Icons.movie_outlined, size: 32, color: context.tvColors.mutedText),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: url == null
          ? placeholder
          : Image.network(
              url!,
              width: width ?? double.infinity,
              height: height ?? double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
