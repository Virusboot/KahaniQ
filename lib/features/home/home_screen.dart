import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/story_poster_card.dart';
import '../../data/models/story_models.dart';
import '../../data/repositories/chat_wallet_repository.dart';
import '../../data/repositories/story_repository.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const List<String> _categories = [
    'For You',
    'Drama',
    'Crime',
    'Romance',
    'Fantasy',
    'Thriller',
    'Horror',
    'Anime',
    'English',
  ];

  String _selectedCategory = 'For You';

  List<StoryItem> _filterStories(List<StoryItem> all) {
    if (_selectedCategory == 'For You' || _selectedCategory == 'Top 50') {
      return all;
    }
    if (_selectedCategory == 'New') {
      return all.where((s) => s.isNew).toList();
    }
    if (_selectedCategory == 'By Creators') {
      return all.reversed.toList();
    }
    final matches = all
        .where((s) => s.genres.any(
            (g) => g.toLowerCase() == _selectedCategory.toLowerCase()))
        .toList();
    return matches.isEmpty ? all : matches;
  }

  @override
  Widget build(BuildContext context) {
    final storiesAsync = ref.watch(storiesProvider);
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      body: SafeArea(
        bottom: false,
        child: storiesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => KahaniQErrorState(
            message: 'Could not load stories. Check your connection and try again.',
            onRetry: () => ref.invalidate(storiesProvider),
          ),
          data: (allStories) {
            if (allStories.isEmpty) {
              return KahaniQEmptyState(
                icon: Icons.auto_stories_outlined,
                title: 'No stories published yet',
                message: 'Pull to refresh or check back soon for new stories.',
                actionLabel: 'Refresh',
                onAction: () => ref.invalidate(storiesProvider),
              );
            }
            final filtered = _filterStories(allStories);
            final featured = allStories.firstWhere(
              (s) => s.isFeatured,
              orElse: () => allStories.first,
            );
            final trending = allStories.where((s) => s.isTrending).toList();
            final newReleased = allStories.where((s) => s.isNew).toList();
            final similarTo = allStories.reversed.toList();
            final popularGames = allStories
                .where((s) =>
                    s.genres.contains('Fantasy') ||
                    s.genres.contains('Adventure'))
                .toList();
            final topStories = allStories;
            final exploreMore = allStories.where((s) => s.isIndian).toList();

            return CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  KahaniQSpacing.pageHorizontal,
                  KahaniQSpacing.sm,
                  KahaniQSpacing.pageHorizontal,
                  KahaniQSpacing.md,
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/kahaniq_wordmark.png',
                      height: 28,
                      fit: BoxFit.contain,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: KahaniQColors.card,
                        borderRadius:
                            BorderRadius.circular(KahaniQSpacing.radiusPill),
                        border: Border.all(color: KahaniQColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            size: 16,
                            color: KahaniQColors.goldAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '5d',
                            style: KahaniQTypography.metadata.copyWith(
                              color: KahaniQColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: KahaniQSpacing.md),
                    GestureDetector(
                      onTap: () => context.push('/profile'),
                      child: ref.watch(apiClientProvider).isLoggedIn
                          ? const CircleAvatar(
                              radius: 17,
                              backgroundColor: KahaniQColors.elevated,
                              backgroundImage: NetworkImage(
                                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
                              ),
                            )
                          : const CircleAvatar(
                              radius: 17,
                              backgroundColor: KahaniQColors.elevated,
                              child: Icon(
                                Icons.person_outline,
                                size: 18,
                                color: KahaniQColors.textSecondary,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // Category Tabs (underline indicator)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: KahaniQSpacing.pageHorizontal,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 20),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final selected = cat == _selectedCategory;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedCategory = cat),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            cat,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w400,
                              color: selected
                                  ? KahaniQColors.textPrimary
                                  : KahaniQColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: 2.5,
                            width: selected ? 24 : 0,
                            decoration: BoxDecoration(
                              color: KahaniQColors.secondaryAccent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // Featured Hero Poster
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  KahaniQSpacing.pageHorizontal,
                  KahaniQSpacing.lg,
                  KahaniQSpacing.pageHorizontal,
                  KahaniQSpacing.xxl,
                ),
                child: GestureDetector(
                  onTap: () => context.push('/story/${featured.id}'),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(KahaniQSpacing.radiusXl),
                      border: Border.all(color: KahaniQColors.border),
                    ),
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(KahaniQSpacing.radiusXl),
                      child: SizedBox(
                        height: 410,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          KahaniQImage(url: featured.posterUrl),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Color(0x990D0D0F),
                                  Color(0xEE0D0D0F),
                                ],
                                stops: [0.35, 0.72, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: KahaniQSpacing.xl,
                            right: KahaniQSpacing.xl,
                            bottom: KahaniQSpacing.xl,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  featured.genres.take(2).join(' • '),
                                  style: KahaniQTypography.metadata.copyWith(
                                    color: KahaniQColors.goldAccent,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  featured.title,
                                  style: KahaniQTypography.displaySerif(
                                    fontSize: 28,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  featured.shortDescription,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: KahaniQTypography.secondary.copyWith(
                                    color: KahaniQColors.textPrimary
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                                const SizedBox(height: KahaniQSpacing.lg),
                                KahaniQPrimaryButton(
                                  label: 'Start Chat',
                                  icon: Icons.chat_bubble_outline_rounded,
                                  onPressed: () =>
                                      context.push('/chat/${featured.id}'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

            // Continue Chat
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Continue Chat',
                onSeeAll: () => context.go('/chats'),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 108,
                child: ref.watch(conversationsProvider).when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => Center(
                    child: TextButton(
                      onPressed: () => context.push('/login'),
                      child: const Text('Sign in to continue your chats'),
                    ),
                  ),
                  data: (threads) {
                    if (threads.isEmpty) {
                      return const Center(
                        child: Text('Start a story to see your recent chats here'),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KahaniQSpacing.pageHorizontal,
                      ),
                      scrollDirection: Axis.horizontal,
                      itemCount: threads.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final thread = threads[index];
                        final story = thread['story'] as Map<String, dynamic>?;
                        final character =
                            thread['character'] as Map<String, dynamic>?;
                        final storyId = thread['storyId'] as String? ??
                            story?['id'] as String? ??
                            '';
                        final storyTitle =
                            story?['title'] as String? ?? 'Interactive Story';
                        final characterName =
                            character?['name'] as String? ?? 'Character';
                        final avatarUrl = resolveStoryPosterUrl(
                          storyId,
                          character?['avatarUrl'] as String? ??
                              story?['posterUrl'] as String?,
                        );
                        final lastMessage =
                            thread['lastMessage'] as String? ?? 'Tap to continue';
                        return GestureDetector(
                          onTap: storyId.isEmpty
                              ? null
                              : () => context.push('/chat/$storyId'),
                          child: Container(
                            width: 268,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: KahaniQColors.card,
                              borderRadius: BorderRadius.circular(
                                KahaniQSpacing.radiusLg,
                              ),
                              border: Border.all(color: KahaniQColors.border),
                            ),
                            child: Row(
                              children: [
                                KahaniQImage(
                                  url: avatarUrl,
                                  width: 58,
                                  height: 78,
                                  borderRadius: BorderRadius.circular(
                                    KahaniQSpacing.radiusSm,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        storyTitle,
                                        style: KahaniQTypography.cardTitle
                                            .copyWith(fontSize: 14.5),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$characterName • $lastMessage',
                                        style: KahaniQTypography.metadata,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 24)),

            // New Released
            SliverToBoxAdapter(
              child: _StoryRail(
                title: _selectedCategory == 'For You'
                    ? 'New Released'
                    : '$_selectedCategory Stories',
                stories: _selectedCategory == 'For You'
                    ? (newReleased.isEmpty ? trending : newReleased)
                    : filtered,
              ),
            ),

            SliverToBoxAdapter(
              child: _StoryRail(
                title: 'Similar to',
                stories: similarTo,
              ),
            ),

            SliverToBoxAdapter(
              child: _StoryRail(
                title: 'Popular Games',
                stories: popularGames.isEmpty ? trending : popularGames,
              ),
            ),

            SliverToBoxAdapter(
              child: _StoryRail(
                title: 'Top Stories',
                stories: topStories,
              ),
            ),

            SliverToBoxAdapter(
              child: _StoryRail(
                title: 'Explore More',
                stories: exploreMore,
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        );
      },
    ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        KahaniQSpacing.pageHorizontal,
        0,
        KahaniQSpacing.pageHorizontal,
        KahaniQSpacing.md,
      ),
      child: Row(
        children: [
          Text(title, style: KahaniQTypography.sectionHeading),
          const Spacer(),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Text(
                'See all',
                style: KahaniQTypography.secondary.copyWith(
                  color: KahaniQColors.brandAccent,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StoryRail extends StatelessWidget {
  const _StoryRail({required this.title, required this.stories});

  final String title;
  final List<StoryItem> stories;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: title),
        SizedBox(
          height: 268,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: KahaniQSpacing.pageHorizontal,
            ),
            scrollDirection: Axis.horizontal,
            itemCount: stories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final story = stories[index];
              return StoryPosterCard(
                title: story.title,
                posterUrl: story.posterUrl,
                subtitle: '${story.genres.first} • ${story.chatCount}',
                onTap: () => context.push('/story/${story.id}'),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
