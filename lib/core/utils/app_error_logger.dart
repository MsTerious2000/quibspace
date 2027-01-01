import 'package:flutter/foundation.dart';

/// Logs error details in debug mode only without exposing them in release builds.
void logDebugError(
  Object error, {
  String? context,
  StackTrace? stackTrace,
}) {
  if (!kDebugMode) return;
  final label = context != null && context.isNotEmpty ? '[$context] ' : '';
  debugPrint('${label}Error: $error');
  if (stackTrace != null) {
    debugPrint('$stackTrace');
  }
}

/// Returns [userMessage] in release mode.
///
/// In debug mode (`kDebugMode`), logs the raw [error] (and optional
/// [stackTrace]) and appends a short `[DEBUG]` description so errors can be
/// tracked easily during development.
String formatUserError(
  String userMessage,
  Object error, {
  String? context,
  StackTrace? stackTrace,
}) {
  if (!kDebugMode) return userMessage;
  logDebugError(error, context: context, stackTrace: stackTrace);
  final label = context != null && context.isNotEmpty ? '[$context] ' : '';
  return '$userMessage\n\n[DEBUG] $label$error';
}
