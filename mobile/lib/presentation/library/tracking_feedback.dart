import 'package:material_ui/material_ui.dart';

/// Runs a tracking change and shows a snackbar if it fails. The controller has already rolled the UI back.
Future<void> runTracking(BuildContext context, Future<void> Function() change) async {
  try {
    await change();
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update: $error')));
    }
  }
}
