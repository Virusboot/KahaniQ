import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/story_poster_card.dart';
import '../../data/mock_catalog.dart';
import '../../data/models/story_models.dart';
import '../../data/repositories/story_repository.dart';

class StoryDetailScreen extends ConsumerStatefulWidget {
  const StoryDetailScreen({super.key, required this.storyId});

  final String storyId;

  @override
  ConsumerState<StoryDetailScreen> createState() => _StoryDetailScreenState();
}

class _StoryDetailScreenState extends ConsumerState<StoryDetailScreen> {
  late List<StoryComment> _comments;
  final TextEditingController _commentController = TextEditingController();

  StoryItem get _story {
    final stories = ref.read(storiesProvider).valueOrNull;
    if (stories != null && stories.isNotEmpty) {
      return stories.firstWhere(
        (s) => s.id == widget.storyId,
        orElse: () => stories.first,
      );
    }
    return MockCatalog.stories.firstWhere(
      (s) => s.id == widget.storyId,
      orElse: () => MockCatalog.stories.first,
    );
  }

  @override
  void initState() {
    super.initState();
    _comments = List.of(_story.comments);
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _openFullScreenImage(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.94),
      builder: (_) => Stack(
        children: [
          Center(
            child: InteractiveViewer(
              child: KahaniQImage(url: url, fit: BoxFit.contain),
            ),
          ),
          Positioned(
            top: 48,
            right: 20,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _addComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _comments.insert(
        0,
        StoryComment(
          id: 'local_${DateTime.now().millisecondsSinceEpoch}',
          username: 'you',
          avatarUrl:
              'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
          timeAgo: 'Just now',
          text: text,
          likes: 0,
        ),
      );
      _commentController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final story = _story;
    final similar =
        MockCatalog.stories.where((s) => s.id != story.id).take(4).toList();

    return Scaffold(
      backgroundColor: KahaniQColors.background,
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(
          KahaniQSpacing.pageHorizontal,
          12,
          KahaniQSpacing.pageHorizontal,
          12,
        ),
        decoration: const BoxDecoration(
          color: KahaniQColors.secondaryBackground,
          border: Border(top: BorderSide(color: KahaniQColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: KahaniQPrimaryButton(
            label: 'Chat Now',
            icon: Icons.chat_bubble_outline_rounded,
            onPressed: () => context.push('/chat/${story.id}'),
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 380,
            pinned: true,
            backgroundColor: KahaniQColors.background,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: KahaniQColors.background.withValues(alpha: 0.7),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: KahaniQColors.textPrimary,
                  ),
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor:
                      KahaniQColors.background.withValues(alpha: 0.7),
                  child: IconButton(
                    icon: const Icon(
                      Icons.share_outlined,
                      size: 20,
                      color: KahaniQColors.textPrimary,
                    ),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: 'https://kahaniq.app/story/${story.id}'),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Story link copied')),
                      );
                    },
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  KahaniQImage(url: story.posterUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x440D0D0F),
                          Colors.transparent,
                          KahaniQColors.background,
                        ],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: KahaniQSpacing.pageHorizontal,
                    right: KahaniQSpacing.pageHorizontal,
                    bottom: 16,
                    child: Text(
                      story.title,
                      style: KahaniQTypography.displaySerif(fontSize: 30),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: KahaniQSpacing.pageHorizontal,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Metadata tags
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...story.genres.map(
                        (g) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: KahaniQColors.card,
                            borderRadius: BorderRadius.circular(
                              KahaniQSpacing.radiusPill,
                            ),
                            border: Border.all(color: KahaniQColors.border),
                          ),
                          child: Text(g, style: KahaniQTypography.metadata),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Stats 2-column card
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: KahaniQColors.card,
                      borderRadius:
                          BorderRadius.circular(KahaniQSpacing.radiusMd),
                      border: Border.all(color: KahaniQColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                story.chatCount,
                                style: KahaniQTypography.cardTitle,
                              ),
                              const SizedBox(height: 2),
                              Text('Chats', style: KahaniQTypography.metadata),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: KahaniQColors.border,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: KahaniQColors.goldAccent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    story.rating.toStringAsFixed(2),
                                    style: KahaniQTypography.cardTitle,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text('Rating', style: KahaniQTypography.metadata),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // About
                  Text('About', style: KahaniQTypography.sectionHeading),
                  const SizedBox(height: 8),
                  Text(story.shortDescription, style: KahaniQTypography.body),
                  const SizedBox(height: 10),
                  Text(
                    story.premise,
                    style: KahaniQTypography.secondary.copyWith(height: 1.55),
                  ),
                  const SizedBox(height: 24),

                  // Media Library
                  if (story.mediaGallery.isNotEmpty) ...[
                    Text('Media Library',
                        style: KahaniQTypography.sectionHeading),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 120,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: story.mediaGallery.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final url = story.mediaGallery[index];
                          return GestureDetector(
                            onTap: () => _openFullScreenImage(url),
                            child: KahaniQImage(
                              url: url,
                              width: 170,
                              height: 120,
                              borderRadius: BorderRadius.circular(
                                KahaniQSpacing.radiusMd,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Story Creator
                  Text('Story Creator', style: KahaniQTypography.sectionHeading),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: KahaniQColors.card,
                      borderRadius:
                          BorderRadius.circular(KahaniQSpacing.radiusLg),
                      border: Border.all(color: KahaniQColors.border),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundImage:
                              NetworkImage(story.creator.avatarUrl),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    story.creator.name,
                                    style: KahaniQTypography.cardTitle,
                                  ),
                                  if (story.creator.isVerified) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 16,
                                      color: KahaniQColors.brandAccent,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${story.creator.publishedStories} stories • ${story.creator.totalChats} chats',
                                style: KahaniQTypography.metadata,
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => context
                              .push('/character/${story.leadCharacterId}'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: KahaniQColors.textPrimary,
                            side: const BorderSide(color: KahaniQColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                KahaniQSpacing.radiusPill,
                              ),
                            ),
                          ),
                          child: const Text('Character'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Comments
                  Text(
                    'Comments (${_comments.length})',
                    style: KahaniQTypography.sectionHeading,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          style: KahaniQTypography.body,
                          decoration: const InputDecoration(
                            hintText: 'Share your thoughts on this story...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _addComment,
                        style: IconButton.styleFrom(
                          backgroundColor: KahaniQColors.elevated,
                          foregroundColor: KahaniQColors.textPrimary,
                        ),
                        icon: const Icon(Icons.send_rounded, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_comments.isEmpty)
                    Text(
                      'No comments yet. Be the first to share a note.',
                      style: KahaniQTypography.secondary,
                    )
                  else
                    ..._comments.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final c = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundImage: NetworkImage(c.avatarUrl),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        c.username,
                                        style: KahaniQTypography.metadata
                                            .copyWith(
                                          color: KahaniQColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        c.timeAgo,
                                        style: KahaniQTypography.metadata,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(c.text, style: KahaniQTypography.body),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _comments[idx] = c.copyWith(
                                              isLiked: !c.isLiked,
                                              likes: c.isLiked
                                                  ? c.likes - 1
                                                  : c.likes + 1,
                                            );
                                          });
                                        },
                                        child: Row(
                                          children: [
                                            Icon(
                                              c.isLiked
                                                  ? Icons.favorite_rounded
                                                  : Icons
                                                      .favorite_border_rounded,
                                              size: 15,
                                              color: c.isLiked
                                                  ? KahaniQColors
                                                      .secondaryAccent
                                                  : KahaniQColors.textSecondary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${c.likes}',
                                              style: KahaniQTypography.metadata,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 18),
                                      GestureDetector(
                                        onTap: () {
                                          showDialog<void>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              backgroundColor:
                                                  KahaniQColors.card,
                                              title: const Text('Report comment'),
                                              content: const Text(
                                                'Flag this comment for review by our moderation team?',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(ctx).pop(),
                                                  child: const Text('Cancel'),
                                                ),
                                                TextButton(
                                                  onPressed: () {
                                                    Navigator.of(ctx).pop();
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Comment reported',
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                  child: const Text('Report'),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                        child: Text(
                                          'Report',
                                          style: KahaniQTypography.metadata,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 24),

                  // Similar Stories
                  Text('Similar Stories',
                      style: KahaniQTypography.sectionHeading),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 268,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: similar.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final s = similar[index];
                        return StoryPosterCard(
                          title: s.title,
                          posterUrl: s.posterUrl,
                          subtitle: s.genres.first,
                          onTap: () => context.push('/story/${s.id}'),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
