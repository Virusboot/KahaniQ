import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import '../models/story_models.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final storyRepositoryProvider = Provider<StoryRepository>(
  (ref) => StoryRepository(ref.watch(apiClientProvider)),
);

final storiesProvider = FutureProvider<List<StoryItem>>((ref) {
  return ref.watch(storyRepositoryProvider).fetchStories();
});

final searchStoriesProvider =
    FutureProvider.family<List<StoryItem>, String>((ref, query) {
  return ref.watch(storyRepositoryProvider).searchStories(query);
});

class StoryRepository {
  StoryRepository(this._api);

  final ApiClient _api;

  Future<List<StoryItem>> fetchStories() async {
    final data = await _api.get('/stories');
    if (data is List) {
      return data.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
    }
    return const [];
  }

  Future<List<StoryItem>> searchStories(String query) async {
    final q = query.trim();
    final data = await _api.get('/stories?q=${Uri.encodeComponent(q)}');
    if (data is List) {
      return data.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
    }
    return const [];
  }

  StoryItem _fromJson(Map<String, dynamic> json) {
    final creatorJson = json['creator'] as Map<String, dynamic>?;
    return StoryItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled',
      shortDescription: json['shortDescription'] as String? ?? '',
      premise: json['premise'] as String? ?? '',
      posterUrl: json['posterUrl'] as String? ?? '',
      mediaGallery: const [],
      genres: (json['genres'] as List?)?.map((e) => e.toString()).toList() ??
          const ['Drama'],
      language: json['language'] as String? ?? 'English',
      chatCount: '${json['chatCount'] ?? 0}',
      rating: (json['ratingAvg'] as num?)?.toDouble() ?? 4.5,
      creator: StoryCreator(
        id: creatorJson?['id'] as String? ?? '',
        name: creatorJson?['name'] as String? ?? 'KAHANIQ Creator',
        handle: creatorJson?['handle'] as String? ?? '@creator',
        avatarUrl: creatorJson?['avatarUrl'] as String? ??
            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=300&q=80',
        isVerified: creatorJson?['isVerified'] as bool? ?? false,
        totalChats: '0',
        publishedStories: 1,
      ),
      leadCharacterId: 'ch1',
      openingNarration: '',
      openingDialogue: '',
      suggestedReplies: const [],
      comments: const [],
      isFeatured: json['isFeatured'] as bool? ?? false,
      isTrending: json['isTrending'] as bool? ?? false,
      isNew: json['isNew'] as bool? ?? true,
    );
  }
}
