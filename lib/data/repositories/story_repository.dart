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
}
