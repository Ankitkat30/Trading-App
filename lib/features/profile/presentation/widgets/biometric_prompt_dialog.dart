import 'package:flutter/material.dart';

/// Upstox-style simulated Face ID / Touch ID prompt dialog.
abstract final class BiometricPromptDialog {
  /// Shown when the user turns ON Biometric Unlock in Setup or Profile.
  static Future<bool> showEnablePrompt(BuildContext context) {
    return _show(
      context,
      title: 'Enable Biometric Unlock',
      subtitle:
          'Verify your Face ID / Fingerprint to save biometric authentication for 021 Trade.',
      confirmLabel: 'Verify & Save',
      cancelLabel: 'Cancel',
    );
  }

  /// Shown when the user taps "Unlock with Biometrics" on the lock screen.
  static Future<bool> showUnlockPrompt(BuildContext context) {
    return _show(
      context,
      title: 'Biometric Authentication',
      subtitle: 'Confirm Face ID / Fingerprint to unlock your 021 Trade account.',
      confirmLabel: 'Authenticate',
      cancelLabel: 'Use PIN Instead',
    );
  }

  static Future<bool> _show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String confirmLabel,
    required String cancelLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.fingerprint_rounded,
                    color: theme.colorScheme.secondary,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () =>
                            Navigator.of(dialogContext).pop(false),
                        child: Text(cancelLabel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(confirmLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return result ?? false;
  }
}
