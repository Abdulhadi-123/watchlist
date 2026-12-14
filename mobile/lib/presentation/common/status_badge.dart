import 'package:material_ui/material_ui.dart';

import '../../domain/library/watch_status.dart';
import '../theme/app_tokens.dart';
import '../theme/tv_colors.dart';

/// A small pill in the status color, e.g. "Watching" over a library poster.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final WatchStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: context.tvColors.status(status),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.onAccent,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
