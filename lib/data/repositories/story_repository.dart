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

String resolveStoryPosterUrl(String storyId, String? rawUrl) =>
    switch (storyId) {
      'hindi_library_test' =>
        'https://kahaniq.enzonic.dev/posters/purani_haveli.jpg',
      'hidden_library_test' =>
        'https://kahaniq.enzonic.dev/posters/hidden_library.jpg',
      'cmxh1nqvz000313awm8t0eh2v' =>
        'https://kahaniq.enzonic.dev/posters/monsoon_library.jpg',
      'cmxzu6jxi00040coe6tcz6v7x' =>
        'https://kahaniq.enzonic.dev/posters/campus_queen.jpg',
      'cmxzu9okw00090coe58ahkeyq' =>
        'https://kahaniq.enzonic.dev/posters/the_cold_ceo.jpg',
      'cmxzucw48000e0coelriqleiz' =>
        'https://kahaniq.enzonic.dev/posters/between_two_hearts.jpg',
      'cmxzudjhe000j0coeaa45e465' =>
        'https://kahaniq.enzonic.dev/posters/the_forced_marriage.jpg',
      'cmxzuet0l000l0coex44w0754' =>
        'https://kahaniq.enzonic.dev/posters/my_ips_officer.jpg',
      'cmxzugp7h000q0coe16bwin5x' =>
        'https://kahaniq.enzonic.dev/posters/the_broken_girl.jpg',
      'cmxzurvx300040cqerbtg5uiv' =>
        'https://kahaniq.enzonic.dev/posters/his_obsession.jpg',
      'cmxzwgy0p000y0coeljzn3txb' =>
        'https://kahaniq.enzonic.dev/posters/professor_my_love.jpg',
      'cmxzwhx5600130coes7apnm86' =>
        'https://kahaniq.enzonic.dev/posters/the_secret_wife.jpg',
      'cmxzwimpt00180coee3x8t6u2' =>
        'https://kahaniq.enzonic.dev/posters/our_second_chance.jpg',
      'cmy03eiqh00040ctlpkr6sjpe' =>
        'https://kahaniq.enzonic.dev/posters/the_gamers_love.jpg',
      'cmy03ybf6000b0cqrzxy9b3ja' =>
        'https://kahaniq.enzonic.dev/posters/the_other_side_of_love.jpg',
      'cmy03x7tb00060cqriohrwib9' =>
        'https://kahaniq.enzonic.dev/posters/the_forbidden_realm.jpg',
      'cmy03w8rz00010cqreasbgawl' =>
        'https://kahaniq.enzonic.dev/posters/the_last_witness.jpg',
      _ => rawUrl ?? '',
    };

class StoryRepository {
  StoryRepository(this._api);

  final ApiClient _api;

  Future<List<StoryItem>> fetchStories() async {
    final data = await _api.get('/stories');
    if (data is List) {
      return data
          .map((e) => _fromJson(e as Map<String, dynamic>))
          .where((s) => !s.title.startsWith('Phase 16'))
          .toList();
    }
    return const [];
  }

  Future<List<StoryItem>> searchStories(String query) async {
    final q = query.trim();
    final data = await _api.get('/stories?q=${Uri.encodeComponent(q)}');
    if (data is List) {
      return data
          .map((e) => _fromJson(e as Map<String, dynamic>))
          .where((s) => !s.title.startsWith('Phase 16'))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> createStory({
    required String title,
    String? shortDescription,
    String? premise,
    String? language,
    List<String>? genres,
  }) async {
    final data = await _api.post('/stories', {
      'title': title,
      if (shortDescription != null) 'shortDescription': shortDescription,
      if (premise != null) 'premise': premise,
      if (language != null) 'language': language,
      if (genres != null) 'genres': genres,
    });
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> createCharacter({
    required String storyId,
    required String name,
    String? personality,
    String? background,
  }) async {
    final data = await _api.post('/characters', {
      'storyId': storyId,
      'name': name,
      if (personality != null) 'personality': personality,
      if (background != null) 'background': background,
    });
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> fetchComments(String storyId) async {
    final data = await _api.get('/stories/$storyId/comments');
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> createComment(String storyId, String text) async {
    final data = await _api.post('/stories/$storyId/comments', {'text': text});
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> rateStory(String storyId, int score) async {
    final data = await _api.post('/stories/$storyId/ratings', {'score': score});
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  StoryItem _fromJson(Map<String, dynamic> json) {
    final creatorJson = json['creator'] as Map<String, dynamic>?;
    return StoryItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled',
      shortDescription: json['shortDescription'] as String? ?? '',
      premise: json['premise'] as String? ?? '',
      posterUrl: resolveStoryPosterUrl(
        json['id'] as String? ?? '',
        json['posterUrl'] as String?,
      ),
      mediaGallery: const [],
      genres: (json['genres'] as List?)?.map((e) => e.toString()).toList() ??
          const ['Drama'],
      language: 'Hindi',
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
