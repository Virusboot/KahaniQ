import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/kahaniq_colors.dart';

class KahaniQImage extends StatelessWidget {
  const KahaniQImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = BorderRadius.zero,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, _) => Shimmer.fromColors(
          baseColor: KahaniQColors.card,
          highlightColor: KahaniQColors.elevated,
          child: Container(
            width: width,
            height: height,
            color: KahaniQColors.card,
          ),
        ),
        errorWidget: (context, _, __) => Container(
          width: width,
          height: height,
          color: KahaniQColors.card,
          alignment: Alignment.center,
          child: const Icon(
            Icons.auto_stories_outlined,
            color: KahaniQColors.textMuted,
            size: 28,
          ),
        ),
      ),
    );
  }
}
