import 'package:material_ui/material_ui.dart';

/// A thin rounded progress bar. Colors come from the theme's ProgressIndicatorThemeData.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.color});

  /// 0.0 to 1.0.
  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(value: value, minHeight: 4, color: color),
    );
  }
}
