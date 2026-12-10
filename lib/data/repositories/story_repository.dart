import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import '../mock_catalog.dart';
import '../models/story_models.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final storyRepositoryProvider = Provider<StoryRepository>(
  (ref) => StoryRepository(ref.watch(apiClientProvider)),
);

class StoryRepository {
  StoryRepository(this._api);

  final ApiClient _api;

  Future<List<StoryItem>> fetchStories() async {
    try {
      await _api.get('/stories');
      // When backend is running, map JSON response to StoryItem list.
      return MockCatalog.stories;
    } catch (_) {
      return MockCatalog.stories;
    }
  }

  Future<List<StoryItem>> searchStories(String query) async {
    final q = query.trim();
    try {
      await _api.get('/stories?q=${Uri.encodeComponent(q)}');
    } catch (_) {}
    if (q.isEmpty) return MockCatalog.stories;
    final lower = q.toLowerCase();
    return MockCatalog.stories
        .where((s) =>
            s.title.toLowerCase().contains(lower) ||
            s.creator.name.toLowerCase().contains(lower) ||
            s.genres.any((g) => g.toLowerCase().contains(lower)))
        .toList();
  }
}
