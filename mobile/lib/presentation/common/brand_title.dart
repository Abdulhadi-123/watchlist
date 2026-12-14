import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// The app's logo mark and name, used in the Browse app bar.
class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.live_tv_rounded, color: AppColors.accent),
        SizedBox(width: AppSpacing.sm),
        Text('TV Time'),
      ],
    );
  }
}
