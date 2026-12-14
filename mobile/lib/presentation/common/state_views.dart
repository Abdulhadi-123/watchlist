import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../theme/tv_colors.dart';
import 'poster_card.dart';

/// Centered icon and message for empty and error states, with an optional action button.
class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.message, this.icon = Icons.info_outline, this.action});

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final muted = context.tvColors.mutedText;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: muted),
            const SizedBox(height: AppSpacing.md),
            Text(message, textAlign: TextAlign.center, style: TextStyle(color: muted)),
            if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
          ],
        ),
      ),
    );
  }
}

/// A grey placeholder shape shown while content loads (a "skeleton"). It is static on purpose: an endless
/// animation would keep widget tests' pumpAndSettle from ever settling.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.tvColors.posterPlaceholder,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    );
  }
}

/// A sliver grid of skeleton poster cards, laid out exactly like the real grid so nothing jumps when data arrives.
class SkeletonPosterGrid extends StatelessWidget {
  const SkeletonPosterGrid({super.key, this.count = 12});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SliverGrid.builder(
      gridDelegate: PosterCard.gridDelegate,
      itemCount: count,
      itemBuilder: (_, _) => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: SkeletonBox()),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(height: 14),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(height: 10, width: 60),
        ],
      ),
    );
  }
}
