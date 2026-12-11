import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import 'story_repository.dart';

final chatWalletRepositoryProvider = Provider<ChatWalletRepository>(
  (ref) => ChatWalletRepository(ref.watch(apiClientProvider)),
);

final conversationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(chatWalletRepositoryProvider).fetchConversations();
});

final walletBalanceProvider = FutureProvider<int>((ref) {
  return ref.watch(chatWalletRepositoryProvider).fetchBalance();
});

final walletTransactionsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(chatWalletRepositoryProvider).fetchTransactions();
});

final currentUserProvider = FutureProvider<Map<String, dynamic>?>((ref) {
  return ref.watch(chatWalletRepositoryProvider).fetchCurrentUser();
});

class ChatWalletRepository {
  ChatWalletRepository(this._api);

  final ApiClient _api;

  Future<List<Map<String, dynamic>>> fetchConversations() async {
    final data = await _api.get('/conversations');
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  Future<int> fetchBalance() async {
    final data = await _api.get('/wallet/balance');
    if (data is Map<String, dynamic>) {
      return (data['coinBalance'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  Future<List<Map<String, dynamic>>> fetchTransactions() async {
    final data = await _api.get('/wallet/transactions');
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>?> fetchCurrentUser() async {
    try {
      final data = await _api.get('/auth/me');
      return data is Map<String, dynamic> ? data : null;
    } catch (_) {
      return null;
    }
  }
}
