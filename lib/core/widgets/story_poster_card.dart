import 'package:flutter/material.dart';
import '../theme/kahaniq_colors.dart';
import '../theme/kahaniq_spacing.dart';
import '../theme/kahaniq_typography.dart';
import 'kahaniq_image.dart';

class StoryPosterCard extends StatelessWidget {
  const StoryPosterCard({
    super.key,
    required this.title,
    required this.posterUrl,
    required this.onTap,
    this.subtitle,
    this.badge,
    this.width = 148,
    this.aspectRatio = 0.70,
  });

  final String title;
  final String posterUrl;
  final String? subtitle;
  final String? badge;
  final double width;
  final double aspectRatio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: aspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  KahaniQImage(
                    url: posterUrl,
                    borderRadius: BorderRadius.circular(KahaniQSpacing.radiusMd),
                  ),
                  if (badge != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: KahaniQColors.background.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(KahaniQSpacing.radiusPill),
                          border: Border.all(color: KahaniQColors.border),
                        ),
                        child: Text(
                          badge!,
                          style: KahaniQTypography.metadata.copyWith(
                            color: KahaniQColors.textPrimary,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: KahaniQSpacing.sm),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KahaniQTypography.cardTitle.copyWith(fontSize: 14.5),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KahaniQTypography.metadata,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
