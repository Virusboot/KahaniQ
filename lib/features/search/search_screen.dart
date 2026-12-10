import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/story_poster_card.dart';
import '../../data/repositories/discovery_repositories.dart';
import '../../data/repositories/story_repository.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  int _tabIndex = 0; // 0: Stories, 1: Characters, 2: Creators
  final List<String> _history = ['Ananya', 'Suryagarh', 'Hinglish', 'Thriller'];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resultsAsync = ref.watch(searchStoriesProvider(_query));

    return Scaffold(
      backgroundColor: KahaniQColors.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  KahaniQSpacing.pageHorizontal,
                  KahaniQSpacing.md,
                  KahaniQSpacing.pageHorizontal,
                  KahaniQSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      'assets/images/kahaniq_wordmark.png',
                      height: 28,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: KahaniQSpacing.md),
                    TextField(
                      controller: _controller,
                      onChanged: (v) => setState(() => _query = v),
                      style: KahaniQTypography.body,
                      decoration: InputDecoration(
                        hintText: 'Search for stories and characters',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: KahaniQColors.textSecondary,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _controller.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            KahaniQSpacing.radiusPill,
                          ),
                          borderSide:
                              const BorderSide(color: KahaniQColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            KahaniQSpacing.radiusPill,
                          ),
                          borderSide:
                              const BorderSide(color: KahaniQColors.border),
                        ),
                      ),
                    ),
                    if (_query.isEmpty) ...[
                      const SizedBox(height: KahaniQSpacing.md),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _history
                            .map(
                              (term) => GestureDetector(
                                onTap: () {
                                  _controller.text = term;
                                  setState(() => _query = term);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: KahaniQColors.card,
                                    borderRadius: BorderRadius.circular(
                                      KahaniQSpacing.radiusPill,
                                    ),
                                    border: Border.all(
                                      color: KahaniQColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    term,
                                    style: KahaniQTypography.metadata,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: KahaniQSpacing.pageHorizontal,
                ),
                child: Row(
                  children: [
                    for (final entry in const [
                      (0, 'Stories'),
                      (1, 'Characters'),
                      (2, 'Creators'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _tabIndex = entry.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _tabIndex == entry.$1
                                  ? KahaniQColors.textPrimary
                                  : KahaniQColors.card,
                              borderRadius: BorderRadius.circular(
                                KahaniQSpacing.radiusPill,
                              ),
                              border: Border.all(
                                color: _tabIndex == entry.$1
                                    ? KahaniQColors.textPrimary
                                    : KahaniQColors.border,
                              ),
                            ),
                            child: Text(
                              entry.$2,
                              style: KahaniQTypography.metadata.copyWith(
                                color: _tabIndex == entry.$1
                                    ? KahaniQColors.background
                                    : KahaniQColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 14)),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  KahaniQSpacing.pageHorizontal,
                  0,
                  KahaniQSpacing.pageHorizontal,
                  12,
                ),
                child: Text(
                  _query.isEmpty ? 'Recommended' : 'Search Results',
                  style: KahaniQTypography.sectionHeading,
                ),
              ),
            ),

            if (_tabIndex == 1)
              _buildCharacterResults()
            else if (_tabIndex == 2)
              _buildCreatorResults()
            else if (resultsAsync.isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (resultsAsync.hasError)
              SliverFillRemaining(
                child: KahaniQErrorState(
                  message: 'Search failed. Please check your connection.',
                  onRetry: () => ref.invalidate(searchStoriesProvider(_query)),
                ),
              )
            else if ((resultsAsync.valueOrNull ?? const []).isEmpty)
              SliverFillRemaining(
                child: KahaniQEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No stories found',
                  message:
                      'Try another keyword or clear your search.',
                  actionLabel: 'Reset search',
                  onAction: () {
                    _controller.clear();
                    setState(() {
                      _query = '';
                    });
                  },
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  KahaniQSpacing.pageHorizontal,
                  0,
                  KahaniQSpacing.pageHorizontal,
                  28,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.56,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final story = (resultsAsync.valueOrNull ?? const [])[index];
                      return StoryPosterCard(
                        title: story.title,
                        posterUrl: story.posterUrl,
                        subtitle: story.creator.name,
                        badge: story.genres.first,
                        width: double.infinity,
                        onTap: () => context.push('/story/${story.id}'),
                      );
                    },
                    childCount: (resultsAsync.valueOrNull ?? const []).length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterResults() {
    final asyncChars = ref.watch(searchCharactersProvider(_query));
    return asyncChars.when(
      loading: () => const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => SliverFillRemaining(
        child: KahaniQErrorState(
          message: 'Could not load characters.',
          onRetry: () => ref.invalidate(searchCharactersProvider(_query)),
        ),
      ),
      data: (chars) {
        if (chars.isEmpty) {
          return const SliverFillRemaining(
            child: KahaniQEmptyState(
              icon: Icons.person_search_outlined,
              title: 'No characters found',
              message: 'Try another character name.',
            ),
          );
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final c = chars[index] as Map<String, dynamic>;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: KahaniQSpacing.pageHorizontal,
                  vertical: 4,
                ),
                leading: KahaniQImage(
                  url: c['portraitUrl'] as String? ?? '',
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(999),
                ),
                title: Text(c['name'] as String? ?? '',
                    style: KahaniQTypography.cardTitle),
                subtitle: Text(c['roleTag'] as String? ?? '',
                    style: KahaniQTypography.metadata),
                onTap: () => context.push('/character/${c['id']}'),
              );
            },
            childCount: chars.length,
          ),
        );
      },
    );
  }

  Widget _buildCreatorResults() {
    final asyncCreators = ref.watch(searchCreatorsProvider(_query));
    return asyncCreators.when(
      loading: () => const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => SliverFillRemaining(
        child: KahaniQErrorState(
          message: 'Could not load creators.',
          onRetry: () => ref.invalidate(searchCreatorsProvider(_query)),
        ),
      ),
      data: (creators) {
        if (creators.isEmpty) {
          return const SliverFillRemaining(
            child: KahaniQEmptyState(
              icon: Icons.people_outline_rounded,
              title: 'No creators found',
              message: 'Try another creator name or handle.',
            ),
          );
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final c = creators[index] as Map<String, dynamic>;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: KahaniQSpacing.pageHorizontal,
                  vertical: 4,
                ),
                leading: KahaniQImage(
                  url: c['avatarUrl'] as String? ?? '',
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(999),
                ),
                title: Text(c['name'] as String? ?? '',
                    style: KahaniQTypography.cardTitle),
                subtitle: Text(c['handle'] as String? ?? '',
                    style: KahaniQTypography.metadata),
                onTap: () => context.push('/creator/${c['id']}'),
              );
            },
            childCount: creators.length,
          ),
        );
      },
    );
  }
}
