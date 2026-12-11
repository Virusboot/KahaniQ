import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/chat_wallet_repository.dart';

class ChatsListScreen extends ConsumerWidget {
  const ChatsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversationsAsync = ref.watch(conversationsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
      ),
      body: conversationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load conversations.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(conversationsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (threads) {
          if (threads.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded, size: 48),
                    const SizedBox(height: 12),
                    Text('No active roleplays', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    const Text(
                      'Start a story from Home to begin chatting with characters.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('Browse Stories'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(conversationsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: threads.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final thread = threads[index];
                final story = thread['story'] as Map<String, dynamic>?;
                final character = thread['character'] as Map<String, dynamic>?;
                final storyId =
                    thread['storyId'] as String? ?? story?['id'] as String? ?? '';
                final storyTitle =
                    story?['title'] as String? ?? 'Interactive Story';
                final characterName =
                    character?['name'] as String? ?? 'Character';
                final lastMessage =
                    thread['lastMessage'] as String? ?? 'Tap to continue';

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        characterName.isNotEmpty
                            ? characterName[0].toUpperCase()
                            : 'K',
                      ),
                    ),
                    title: Text(
                      storyTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '$characterName • $lastMessage',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: storyId.isEmpty
                        ? null
                        : () => context.push('/chat/$storyId'),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
