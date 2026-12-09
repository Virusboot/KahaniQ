class StoryCreator {
  const StoryCreator({
    required this.id,
    required this.name,
    required this.handle,
    required this.avatarUrl,
    required this.isVerified,
    required this.totalChats,
    required this.publishedStories,
  });

  final String id;
  final String name;
  final String handle;
  final String avatarUrl;
  final bool isVerified;
  final String totalChats;
  final int publishedStories;
}

class StoryComment {
  const StoryComment({
    required this.id,
    required this.username,
    required this.avatarUrl,
    required this.timeAgo,
    required this.text,
    required this.likes,
    this.replyCount = 0,
    this.isLiked = false,
  });

  final String id;
  final String username;
  final String avatarUrl;
  final String timeAgo;
  final String text;
  final int likes;
  final int replyCount;
  final bool isLiked;

  StoryComment copyWith({int? likes, bool? isLiked}) {
    return StoryComment(
      id: id,
      username: username,
      avatarUrl: avatarUrl,
      timeAgo: timeAgo,
      text: text,
      likes: likes ?? this.likes,
      replyCount: replyCount,
      isLiked: isLiked ?? this.isLiked,
    );
  }
}

class StoryCharacter {
  const StoryCharacter({
    required this.id,
    required this.name,
    required this.roleTag,
    required this.portraitUrl,
    required this.introduction,
    required this.personality,
    required this.background,
    required this.genre,
    required this.scenario,
    required this.creatorId,
    required this.relatedStoryIds,
  });

  final String id;
  final String name;
  final String roleTag;
  final String portraitUrl;
  final String introduction;
  final String personality;
  final String background;
  final String genre;
  final String scenario;
  final String creatorId;
  final List<String> relatedStoryIds;
}

class StoryItem {
  const StoryItem({
    required this.id,
    required this.title,
    required this.shortDescription,
    required this.premise,
    required this.posterUrl,
    required this.mediaGallery,
    required this.genres,
    required this.language,
    required this.chatCount,
    required this.rating,
    required this.creator,
    required this.leadCharacterId,
    required this.openingNarration,
    required this.openingDialogue,
    required this.suggestedReplies,
    required this.comments,
    this.isFeatured = false,
    this.isTrending = false,
    this.isNew = false,
    this.isIndian = false,
  });

  final String id;
  final String title;
  final String shortDescription;
  final String premise;
  final String posterUrl;
  final List<String> mediaGallery;
  final List<String> genres;
  final String language; // English, Hindi, Hinglish
  final String chatCount;
  final double rating;
  final StoryCreator creator;
  final String leadCharacterId;
  final String openingNarration;
  final String openingDialogue;
  final List<String> suggestedReplies;
  final List<StoryComment> comments;
  final bool isFeatured;
  final bool isTrending;
  final bool isNew;
  final bool isIndian;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.isUser,
    this.narration,
    this.dialogue,
    required this.timestamp,
  });

  final String id;
  final bool isUser;
  final String? narration;
  final String? dialogue;
  final String timestamp;
}

class ChatThread {
  const ChatThread({
    required this.storyId,
    required this.characterName,
    required this.characterAvatar,
    required this.storyTitle,
    required this.lastMessage,
    required this.updatedAt,
    required this.progress,
    this.unreadCount = 0,
  });

  final String storyId;
  final String characterName;
  final String characterAvatar;
  final String storyTitle;
  final String lastMessage;
  final String updatedAt;
  final double progress;
  final int unreadCount;
}

class CoinPackage {
  const CoinPackage({
    required this.id,
    required this.baseCoins,
    required this.bonusCoins,
    required this.priceInr,
    this.isLimitedOffer = false,
    this.badgeText,
  });

  final String id;
  final int baseCoins;
  final int bonusCoins;
  final int priceInr;
  final bool isLimitedOffer;
  final String? badgeText;

  int get totalCoins => baseCoins + bonusCoins;
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.coinsDelta,
    required this.date,
  });

  final String id;
  final String title;
  final String subtitle;
  final int coinsDelta;
  final String date;
}
