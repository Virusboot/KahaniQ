import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../core/widgets/state_views.dart';
import '../../data/repositories/story_repository.dart';

final creatorDetailProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
  final res = await ref.watch(apiClientProvider).get('/creators/$id');
  return res as Map<String, dynamic>;
});

class CreatorProfileScreen extends ConsumerWidget {
  const CreatorProfileScreen({super.key, required this.creatorId});

  final String creatorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncCreator = ref.watch(creatorDetailProvider(creatorId));

    return Scaffold(
      backgroundColor: KahaniQColors.background,
      appBar: AppBar(title: const Text('Creator')),
      body: asyncCreator.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => KahaniQErrorState(
          message: 'Creator not found or unavailable.',
          onRetry: () => ref.invalidate(creatorDetailProvider(creatorId)),
        ),
        data: (creator) {
          final name = creator['name'] as String? ?? 'Creator';
          final handle = creator['handle'] as String? ?? '';
          final avatarUrl = creator['avatarUrl'] as String? ?? '';
          final isVerified = creator['isVerified'] as bool? ?? false;

          return Padding(
            padding: const EdgeInsets.all(KahaniQSpacing.pageHorizontal),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: KahaniQColors.card,
                    borderRadius:
                        BorderRadius.circular(KahaniQSpacing.radiusLg),
                    border: Border.all(color: KahaniQColors.border),
                  ),
                  child: Row(
                    children: [
                      KahaniQImage(
                        url: avatarUrl,
                        width: 64,
                        height: 64,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    style: KahaniQTypography.sectionHeading,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isVerified) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.verified_rounded,
                                    size: 18,
                                    color: KahaniQColors.brandAccent,
                                  ),
                                ],
                              ],
                            ),
                            if (handle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(handle, style: KahaniQTypography.secondary),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
