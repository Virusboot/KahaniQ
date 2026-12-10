import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import 'story_repository.dart';

final characterRepositoryProvider = Provider<CharacterRepository>(
  (ref) => CharacterRepository(ref.watch(apiClientProvider)),
);

final creatorRepositoryProvider = Provider<CreatorRepository>(
  (ref) => CreatorRepository(ref.watch(apiClientProvider)),
);

class CharacterRepository {
  CharacterRepository(this._api);
  final ApiClient _api;

  Future<List<dynamic>> search(String query) async {
    final res = await _api.get('/characters?q=${Uri.encodeComponent(query)}');
    return res is List ? res : const [];
  }
}

class CreatorRepository {
  CreatorRepository(this._api);
  final ApiClient _api;

  Future<List<dynamic>> search(String query) async {
    final res = await _api.get('/creators?q=${Uri.encodeComponent(query)}');
    return res is List ? res : const [];
  }
}
