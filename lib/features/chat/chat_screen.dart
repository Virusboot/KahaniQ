import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/mock_catalog.dart';
import '../../data/models/story_models.dart';
import '../../data/repositories/chat_wallet_repository.dart';
import '../../data/repositories/story_repository.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.storyId});

  final String storyId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late List<ChatMessage> _messages;
  bool _isTyping = false;
  bool _showScrollToBottom = false;
  int _freeMessagesRemaining = 4;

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

  StoryCharacter get _character => MockCatalog.characters.firstWhere(
        (c) => c.id == _story.leadCharacterId,
        orElse: () => MockCatalog.characters.first,
      );

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _messages = [
      ChatMessage(
        id: 'm0',
        isUser: false,
        narration: _story.openingNarration,
        dialogue: _story.openingDialogue,
        timestamp: 'Now',
      ),
    ];
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final data = await ref
          .read(apiClientProvider)
          .get('/conversations/${widget.storyId}/messages');
      if (!mounted || data is! List || data.isEmpty) return;
      final loaded = data.whereType<Map<String, dynamic>>().map((m) {
        final role = m['role'] as String? ?? 'assistant';
        return ChatMessage(
          id: m['id'] as String? ?? '${DateTime.now().millisecondsSinceEpoch}',
          isUser: role == 'user',
          narration: m['narration'] as String? ?? '',
          dialogue: m['content'] as String? ?? m['dialogue'] as String? ?? '',
          timestamp: m['createdAt'] as String? ?? '',
        );
      }).toList();
      if (loaded.isNotEmpty) {
        setState(() => _messages = loaded);
        _scrollToBottom();
      }
    } catch (_) {
      // Keep opening message if no existing conversation or offline.
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final current = _scrollController.offset;
    final shouldShow = (maxScroll - current) > 160;
    if (shouldShow != _showScrollToBottom) {
      setState(() => _showScrollToBottom = shouldShow);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _isTyping) return;

    if (_freeMessagesRemaining <= 0) {
      _showLimitBottomSheet();
      return;
    }

    _inputController.clear();
    final idempotencyKey = 'msg_${DateTime.now().millisecondsSinceEpoch}';
    setState(() {
      _freeMessagesRemaining--;
      _messages.add(
        ChatMessage(
          id: 'u_${DateTime.now().millisecondsSinceEpoch}',
          isUser: true,
          dialogue: text,
          timestamp: 'Now',
        ),
      );
      _isTyping = true;
    });

    _scrollToBottom();

    try {
      final res = await ref.read(apiClientProvider).post(
        '/chat/${widget.storyId}',
        {'message': text, 'idempotencyKey': idempotencyKey},
      ) as Map<String, dynamic>;

      if (!mounted) return;
      ref.invalidate(walletBalanceProvider);
      ref.invalidate(walletTransactionsProvider);
      ref.invalidate(conversationsProvider);
      setState(() {
        _isTyping = false;
        _messages.add(
          ChatMessage(
            id: 'a_${DateTime.now().millisecondsSinceEpoch}',
            isUser: false,
            narration: res['narration'] as String?,
            dialogue: res['dialogue'] as String?,
            timestamp: 'Now',
          ),
        );
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTyping = false);
      final isUnauthorized = e.toString().contains('(401)');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isUnauthorized
                ? 'Please sign in to chat with characters.'
                : 'Could not reach story server. Please try again.',
          ),
          action: isUnauthorized
              ? SnackBarAction(
                  label: 'Sign In',
                  onPressed: () => context.push('/login'),
                )
              : null,
        ),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showLimitBottomSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: KahaniQColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Continue Your Story',
                style: KahaniQTypography.screenHeading.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 8),
              Text(
                'You have used your free daily messages for this chapter. Unlock more messages with your KAHANIQ Coins.',
                style: KahaniQTypography.secondary,
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: KahaniQColors.card,
                  borderRadius: BorderRadius.circular(KahaniQSpacing.radiusMd),
                  border: Border.all(color: KahaniQColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Available Balance',
                            style: KahaniQTypography.metadata),
                        const SizedBox(height: 4),
                        Text('120 Coins', style: KahaniQTypography.cardTitle),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Chapter Cost', style: KahaniQTypography.metadata),
                        const SizedBox(height: 4),
                        Text(
                          '10 Coins / 20 msgs',
                          style: KahaniQTypography.secondary.copyWith(
                            color: KahaniQColors.goldAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              KahaniQPrimaryButton(
                label: 'Recharge & Continue',
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.go('/store');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _regenerateLastResponse() {
    if (_isTyping) return;
    final lastIdx = _messages.lastIndexWhere((m) => !m.isUser);
    if (lastIdx == -1) return;
    setState(() {
      _messages.removeAt(lastIdx);
      _isTyping = true;
    });
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      ref.invalidate(walletBalanceProvider);
      ref.invalidate(walletTransactionsProvider);
      ref.invalidate(conversationsProvider);
      setState(() {
        _isTyping = false;
        _messages.add(
          ChatMessage(
            id: 'a_${DateTime.now().millisecondsSinceEpoch}',
            isUser: false,
            narration:
                '${_character.name} glances toward the window, choosing their next words carefully.',
            dialogue:
                '"Let’s start over for a second. What brought you here tonight, really?"',
            timestamp: 'Now',
          ),
        );
      });
      _scrollToBottom();
    });
  }

  Future<void> _showMemorySheet() async {
    List<dynamic> facts = const [];
    Map<String, dynamic> storyState = const {};
    Map<String, dynamic> storyEngine = const {};
    try {
      final res = await ref
          .read(apiClientProvider)
          .get('/memories/${widget.storyId}');
      if (res is List) facts = res;
    } catch (_) {}
    try {
      final stateRes = await ref
          .read(apiClientProvider)
          .get('/story-state/${widget.storyId}');
      if (stateRes is Map<String, dynamic>) storyState = stateRes;
    } catch (_) {}
    try {
      final engineRes = await ref
          .read(apiClientProvider)
          .get('/story-engine/${widget.storyId}');
      if (engineRes is Map<String, dynamic>) storyEngine = engineRes;
    } catch (_) {}

    if (!mounted) return;
    final inventory = (storyState['inventory'] as List?) ?? const [];
    final clues = (storyState['clues'] as List?) ?? const [];
    final engineObjectives = (storyEngine['objectives'] as List?) ?? const [];
    final objectives = engineObjectives.isNotEmpty
        ? engineObjectives
        : ((storyState['objectives'] as List?) ?? const []);
    final currentChapter = storyEngine['currentChapter'] as Map<String, dynamic>?;
    final currentScene = storyEngine['currentScene'] as Map<String, dynamic>?;
    final ending = storyEngine['ending'] as Map<String, dynamic>?;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Story Memory', style: KahaniQTypography.sectionHeading),
              if (currentChapter != null || currentScene != null) ...[
                const SizedBox(height: 6),
                Text(
                  [
                    if (currentChapter != null) currentChapter['title'],
                    if (currentScene != null) currentScene['title'],
                  ].whereType<String>().join(' • '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB58AF5),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (ending != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Ending Reached: ${ending['title'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE6BC69),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              if (facts.isEmpty)
                Text(
                  '${_character.name} remembers your key choices and emotional tone in ${_story.title}.',
                  style: KahaniQTypography.secondary,
                )
              else
                ...facts.take(5).map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• ${(f as Map<String, dynamic>)['fact'] ?? ''}',
                          style: KahaniQTypography.secondary,
                        ),
                      ),
                    ),
              if (inventory.isNotEmpty ||
                  clues.isNotEmpty ||
                  objectives.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Story State', style: KahaniQTypography.cardTitle),
                const SizedBox(height: 6),
                if (inventory.isNotEmpty)
                  Text(
                    'Inventory: ${inventory.map((e) => (e as Map)['name']).join(', ')}',
                    style: KahaniQTypography.metadata,
                  ),
                if (clues.isNotEmpty)
                  Text(
                    'Clues: ${clues.map((e) => (e as Map)['title']).join(', ')}',
                    style: KahaniQTypography.metadata,
                  ),
                if (objectives.isNotEmpty)
                  Text(
                    'Objectives: ${objectives.map((e) => (e as Map)['title']).join(', ')}',
                    style: KahaniQTypography.metadata,
                  ),
              ],
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline_rounded,
                    color: KahaniQColors.error),
                title: const Text('Reset chapter memory'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Chapter memory cleared')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMoreOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.refresh_rounded),
              title: const Text('Regenerate last response'),
              onTap: () {
                Navigator.of(ctx).pop();
                _regenerateLastResponse();
              },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_border_rounded),
              title: const Text('Story information'),
              onTap: () {
                Navigator.of(ctx).pop();
                context.push('/story/${_story.id}');
              },
            ),
            ListTile(
              leading: const Icon(Icons.psychology_outlined),
              title: const Text('Memory management'),
              onTap: () {
                Navigator.of(ctx).pop();
                _showMemorySheet();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      appBar: AppBar(
        backgroundColor: KahaniQColors.secondaryBackground,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: GestureDetector(
          onTap: () => context.push('/character/${_character.id}'),
          child: Row(
            children: [
              KahaniQImage(
                url: _character.portraitUrl,
                width: 36,
                height: 36,
                borderRadius: BorderRadius.circular(999),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KahaniQTypography.cardTitle.copyWith(fontSize: 15),
                    ),
                    Text(
                      '${_character.name} • ${_story.genres.firstOrNull ?? 'Story'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KahaniQTypography.metadata,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz_rounded),
            onPressed: _showMoreOptions,
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(
                  KahaniQSpacing.pageHorizontal,
                  8,
                  KahaniQSpacing.pageHorizontal,
                  0,
                ),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: KahaniQColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: KahaniQColors.border),
                ),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: KahaniQImage(
                        url: _story.posterUrl,
                        width: 110,
                        height: 145,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _story.shortDescription,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: KahaniQTypography.body.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Column(
                          children: [
                            Text(
                              '${_story.chatCount}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFFFA756),
                              ),
                            ),
                            const Text(
                              'Played',
                              style: TextStyle(
                                fontSize: 11,
                                color: KahaniQColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            Text(
                              _story.ratingAvg.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: KahaniQColors.textPrimary,
                              ),
                            ),
                            const Text(
                              'Rating',
                              style: TextStyle(
                                fontSize: 11,
                                color: KahaniQColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const Column(
                          children: [
                            Text(
                              'Free',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFE6BC69),
                              ),
                            ),
                            Text(
                              'Per Message',
                              style: TextStyle(
                                fontSize: 11,
                                color: KahaniQColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: KahaniQColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFFA756).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '📖 Play Guide',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFFA756),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_character.name.split(' ').first}: "Main tumhara intezaar kar rahi thi... choice is yours 😉"',
                            style: KahaniQTypography.secondary.copyWith(
                              fontSize: 12.5,
                              color: KahaniQColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!ref.watch(apiClientProvider).isLoggedIn)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(
                    KahaniQSpacing.pageHorizontal,
                    10,
                    KahaniQSpacing.pageHorizontal,
                    0,
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: KahaniQColors.secondaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: KahaniQColors.secondaryAccent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Sign in to start chatting and save your story progress.',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          await context.push('/login');
                          if (mounted) setState(() {});
                        },
                        child: const Text('Sign In'),
                      ),
                    ],
                  ),
                ),
              Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(
                horizontal: KahaniQSpacing.pageHorizontal,
                vertical: KahaniQSpacing.lg,
              ),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${_character.name.split(' ').first} is writing...',
                      style: KahaniQTypography.narrativeItalic.copyWith(
                        fontSize: 13.5,
                      ),
                    ),
                  );
                }

                final msg = _messages[index];
                if (!msg.isUser &&
                    (msg.narration ?? '').trim().isEmpty &&
                    (msg.dialogue ?? '').trim().isEmpty) {
                  return const SizedBox.shrink();
                }
                if (msg.isUser) {
                  return Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 18, left: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: KahaniQColors.elevated,
                        borderRadius:
                            BorderRadius.circular(KahaniQSpacing.radiusLg),
                        border: Border.all(color: KahaniQColors.border),
                      ),
                      child: Text(
                        msg.dialogue ?? '',
                        style: KahaniQTypography.body,
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 22, right: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (msg.narration != null) ...[
                        Text(
                          msg.narration!,
                          style: KahaniQTypography.narrativeItalic,
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (msg.dialogue != null) ...[
                        Text(
                          '${_character.name.split(' ').first}:',
                          style: KahaniQTypography.metadata.copyWith(
                            color: KahaniQColors.brandAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          msg.dialogue!,
                          style: KahaniQTypography.body.copyWith(
                            fontSize: 15.5,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),

          // Suggested responses
          if (_story.suggestedReplies.isNotEmpty)
            SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: KahaniQSpacing.pageHorizontal,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: _story.suggestedReplies.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final reply = _story.suggestedReplies[index];
                  return GestureDetector(
                    onTap: () => _sendMessage(reply),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: KahaniQColors.card,
                        borderRadius:
                            BorderRadius.circular(KahaniQSpacing.radiusPill),
                        border: Border.all(color: KahaniQColors.border),
                      ),
                      child: Text(
                        reply,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KahaniQTypography.metadata.copyWith(
                          color: KahaniQColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          // Composer
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              color: KahaniQColors.background,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      style: KahaniQTypography.body,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Write your response...',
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
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _sendMessage(),
                    style: IconButton.styleFrom(
                      backgroundColor: KahaniQColors.textPrimary,
                      foregroundColor: KahaniQColors.background,
                    ),
                    icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      if (_showScrollToBottom)
        Positioned(
          right: 16,
          bottom: 112,
          child: FloatingActionButton.small(
            backgroundColor: KahaniQColors.elevated,
            foregroundColor: KahaniQColors.textPrimary,
            onPressed: _scrollToBottom,
            child: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
        ),
      ],
    ),
    );
  }
}
