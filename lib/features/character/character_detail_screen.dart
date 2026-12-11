import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/mock_catalog.dart';
import '../../data/repositories/discovery_repositories.dart';
import '../../data/repositories/story_repository.dart';

class CharacterDetailScreen extends ConsumerWidget {
  const CharacterDetailScreen({super.key, required this.characterId});

  final String characterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apiCharacters =
        ref.watch(searchCharactersProvider('')).valueOrNull ?? const [];
    final apiStories = ref.watch(storiesProvider).valueOrNull ?? const [];
    final matchedApiChar = apiCharacters
        .whereType<Map<String, dynamic>>()
        .cast<Map<String, dynamic>?>()
        .firstWhere((c) => c?['id'] == characterId, orElse: () => null);

    final character = MockCatalog.characters.firstWhere(
      (c) => c.id == characterId,
      orElse: () => MockCatalog.characters.first,
    );
    final displayName =
        matchedApiChar?['name'] as String? ?? character.name;
    final creator = MockCatalog.creators.firstWhere(
      (c) => c.id == character.creatorId,
      orElse: () => MockCatalog.creators.first,
    );
    final targetStoryId = (matchedApiChar?['storyId'] as String?) ??
        (character.relatedStoryIds.isNotEmpty
            ? character.relatedStoryIds.first
            : (apiStories.isNotEmpty
                ? apiStories.first.id
                : MockCatalog.stories.first.id));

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
            label: 'Start Chat with ${displayName.split(' ').first}',
            icon: Icons.chat_bubble_outline_rounded,
            onPressed: () => context.push('/chat/$targetStoryId'),
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            backgroundColor: KahaniQColors.background,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  KahaniQImage(url: character.portraitUrl),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          character.roleTag,
                          style: KahaniQTypography.metadata.copyWith(
                            color: KahaniQColors.goldAccent,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          character.name,
                          style: KahaniQTypography.displaySerif(fontSize: 30),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(KahaniQSpacing.pageHorizontal),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailBlock(title: 'Introduction', body: character.introduction),
                  _DetailBlock(title: 'Personality', body: character.personality),
                  _DetailBlock(title: 'Background', body: character.background),
                  _DetailBlock(title: 'Scenario', body: character.scenario),
                  Text('Creator', style: KahaniQTypography.sectionHeading),
                  const SizedBox(height: 8),
                  Text(
                    '${creator.name} (${creator.handle})',
                    style: KahaniQTypography.secondary,
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: KahaniQTypography.sectionHeading),
          const SizedBox(height: 6),
          Text(body, style: KahaniQTypography.body),
        ],
      ),
    );
  }
}
