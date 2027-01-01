import 'package:material_ui/material_ui.dart';

/// Shared UI feedback helpers so screens handle transient messages uniformly.
extension AppFeedbackX on BuildContext {
  void showAppSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
