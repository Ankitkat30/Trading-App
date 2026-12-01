import 'package:flutter/material.dart';

/// Displays a floating, horizontally swipe-dismissible SnackBar.
abstract final class AppSnackBar {
  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 2),
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
          dismissDirection: DismissDirection.horizontal,
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }
}
