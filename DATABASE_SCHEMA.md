# KAHANIQ Database Schema (PostgreSQL + Prisma)

## Core Identity & Creators
- **User**: Primary auth entity (`id`, `email`, `passwordHash`).
- **Profile**: Public/private user profile (`username`, `bio`, `avatarUrl`, `language`, `streak`).
- **Creator**: Verified/unverified story & character authors (`name`, `handle`, `isVerified`).

## Storytelling & Media
- **Story**: Published or draft stories (`title`, `shortDescription`, `premise`, `posterUrl`, `language`, `genres[]`, `chatCount`, `ratingAvg`).
- **StoryVersion**: Versioned opening narration, dialogue, and suggested replies.
- **Character**: Roleplay character definitions (`name`, `roleTag`, `personality`, `background`, `speakingStyle`, `scenario`, `systemPrompt`).
- **Media**: Ordered story gallery images (`url`, `sortOrder`).

## Interactive Chat & Engagement
- **Conversation**: Unique `(userId, storyId)` thread linking a user to a story & lead character.
- **Message**: Persisted narrative (`narration`) and dialogue (`dialogue`) blocks indexed by `(conversationId, createdAt)`.
- **StoryProgress**: Per-user reading/chat progress (`0.0` to `1.0`).
- **Comment**, **Like**, **Rating**: User engagement entities on stories.

## AI Memory & Relationship Isolation
- **MemoryFact**: Per-user, per-story isolated facts extracted from conversations (`userId`, `storyId`, `fact`, `importance`).
- **MemorySummary**: Rolling scene summaries per conversation.
- **RelationshipState**: Per-user character affinity, trust, and mood (`affinity`, `trust`, `mood`).

## Server-Authoritative Wallet
- **Wallet**: Server-owned `coinBalance` per user.
- **Transaction**: Atomic ledger with `idempotencyKey` (`@unique`), `type` (`DEBIT_AI_CHAT`, `REFUND_AI_FAILURE`, `DAILY_BONUS`, `VERIFIED_PURCHASE`), `coinsDelta`, and `status`.
