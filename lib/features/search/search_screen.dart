import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/story_poster_card.dart';
import '../../data/repositories/story_repository.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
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

            if (resultsAsync.isLoading)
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
}
