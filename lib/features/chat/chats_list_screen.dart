import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../data/mock_catalog.dart';

class ChatsListScreen extends StatelessWidget {
  const ChatsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final threads = MockCatalog.initialThreads;

    return Scaffold(
      backgroundColor: KahaniQColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(KahaniQSpacing.pageHorizontal),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Image.asset(
                'assets/images/kahaniq_wordmark.png',
                height: 28,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 20),
            ...threads.map(
              (thread) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  onTap: () => context.push('/chat/${thread.storyId}'),
                  borderRadius: BorderRadius.circular(KahaniQSpacing.radiusLg),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        KahaniQImage(
                          url: thread.characterAvatar,
                          width: 54,
                          height: 54,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                thread.storyTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KahaniQTypography.cardTitle,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                thread.lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KahaniQTypography.secondary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              thread.updatedAt,
                              style: KahaniQTypography.metadata,
                            ),
                            const SizedBox(height: 6),
                            if (thread.unreadCount > 0)
                              Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: KahaniQColors.secondaryAccent,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${thread.unreadCount}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 20),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
