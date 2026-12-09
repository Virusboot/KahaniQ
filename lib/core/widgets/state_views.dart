import 'package:flutter/material.dart';
import '../theme/kahaniq_colors.dart';
import '../theme/kahaniq_spacing.dart';
import '../theme/kahaniq_typography.dart';

class KahaniQEmptyState extends StatelessWidget {
  const KahaniQEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KahaniQSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: KahaniQColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: KahaniQColors.border),
              ),
              child: Icon(icon, color: KahaniQColors.textSecondary, size: 28),
            ),
            const SizedBox(height: KahaniQSpacing.lg),
            Text(title, style: KahaniQTypography.sectionHeading, textAlign: TextAlign.center),
            const SizedBox(height: KahaniQSpacing.sm),
            Text(
              message,
              style: KahaniQTypography.secondary,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: KahaniQSpacing.xl),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: KahaniQColors.textPrimary,
                  side: const BorderSide(color: KahaniQColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(KahaniQSpacing.radiusPill),
                  ),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class KahaniQErrorState extends StatelessWidget {
  const KahaniQErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.isOffline = false,
  });

  final String message;
  final VoidCallback onRetry;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    return KahaniQEmptyState(
      icon: isOffline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: isOffline ? 'You appear to be offline' : 'Something went wrong',
      message: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}
