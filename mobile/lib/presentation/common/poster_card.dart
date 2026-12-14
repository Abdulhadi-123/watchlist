import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../theme/tv_colors.dart';
import 'poster.dart';
import 'progress_bar.dart';

/// The grid cell used by Browse, TMDB results and My Library: poster, optional badge and progress, name, subtitle.
class PosterCard extends StatelessWidget {
  const PosterCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.posterUrl,
    this.onTap,
    this.badge,
    this.progress,
    this.busy = false,
  });

  /// Grid layout for poster cards: as many ~170 px columns as fit, so a wide window simply shows more columns.
  static const gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 170,
    mainAxisSpacing: AppSpacing.lg,
    crossAxisSpacing: AppSpacing.md,
    childAspectRatio: 0.54,
  );

  final String title;
  final String subtitle;
  final String? posterUrl;
  final VoidCallback? onTap;

  /// Shown over the poster's top-left corner.
  final Widget? badge;

  /// 0.0 to 1.0; null hides the bar.
  final double? progress;

  /// Dims the poster and shows a spinner (e.g. while importing).
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The poster takes whatever height the text leaves, so the card never overflows its grid cell.
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Poster(url: posterUrl),
                if (badge != null) Positioned(top: AppSpacing.sm, left: AppSpacing.sm, child: badge!),
                // Progress sits on the poster, so cards with and without it keep the same poster height.
                if (progress != null)
                  Positioned(
                    left: AppSpacing.sm,
                    right: AppSpacing.sm,
                    bottom: AppSpacing.sm,
                    child: ProgressBar(value: progress!),
                  ),
                if (busy)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.tvColors.scrim.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.titleSmall),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: context.tvColors.mutedText),
          ),
        ],
      ),
    );
  }
}

/// The same layout as [PosterCard.gridDelegate] for a short list inside another scroll view. Unlike a shrink-wrapped
/// GridView it is not a Scrollable itself, so the outer list scrolls normally and can scroll a card into view.
class PosterWrap extends StatelessWidget {
  const PosterWrap({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const delegate = PosterCard.gridDelegate;
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final columns = (width / (delegate.maxCrossAxisExtent + delegate.crossAxisSpacing)).ceil().clamp(1, 100);
      final cardWidth = (width - delegate.crossAxisSpacing * (columns - 1)) / columns;
      return Wrap(
        spacing: delegate.crossAxisSpacing,
        runSpacing: delegate.mainAxisSpacing,
        children: [
          for (final child in children)
            SizedBox(width: cardWidth, height: cardWidth / delegate.childAspectRatio, child: child),
        ],
      );
    });
  }
}
