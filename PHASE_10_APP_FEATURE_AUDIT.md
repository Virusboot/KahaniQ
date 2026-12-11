# KAHANIQ — PHASE 10: INITIAL APPLICATION FEATURE AUDIT

## Screen-by-Screen & Feature Classification

| Screen / Feature | Status | Backend Integration | Mock Data / Gaps |
| --- | --- | --- | --- |
| **Home** (`home_screen.dart`) | PARTIALLY COMPLETE | `storiesProvider` (`GET /stories`) | Continue Reading section uses `MockCatalog.initialThreads` |
| **Search & Discovery** (`search_screen.dart`) | COMPLETE | `searchStoriesProvider`, `searchCharactersProvider`, `searchCreatorsProvider` | Connected to `/stories`, `/characters`, `/creators` |
| **Story Detail** (`story_detail_screen.dart`) | MOCK DATA ONLY | None | Uses `MockCatalog.stories` instead of `GET /stories/:id` |
| **Character Detail** (`character_detail_screen.dart`) | MOCK DATA ONLY | None | Uses `MockCatalog.characters`, `MockCatalog.creators`, `MockCatalog.stories` |
| **AI Roleplay Chat** (`chat_screen.dart`) | PARTIALLY COMPLETE | `POST /chat/:storyId` (if wired) | Uses `MockCatalog.stories` & `MockCatalog.characters` for metadata |
| **Chats List** (`chats_list_screen.dart`) | MOCK DATA ONLY | None | Uses `MockCatalog.initialThreads` |
| **Store & Wallet** (`store_screen.dart`) | PARTIALLY COMPLETE | `WalletController` | Uses `MockCatalog.coinPackages` and `MockCatalog.transactions` |
| **Creator Studio** (`creator_studio_screen.dart`) | PARTIALLY COMPLETE | Inspecting `POST /stories` | Needs verification |
| **Creator Profile** (`creator_profile_screen.dart`) | PARTIALLY COMPLETE | `GET /creators` | Needs verification |
| **User Profile & Settings** (`profile_screen.dart`, `settings_screen.dart`) | PARTIALLY COMPLETE | Auth & local prefs | Needs verification |
| **Auth / Onboarding / Splash** | COMPLETE | `POST /auth/login`, `POST /auth/register` | JWT + secure storage |

## Priority Fixes for Phase 10
1. Add `GET /chat/conversations` (and `GET /chat/conversations/:storyId/messages`, `DELETE /chat/conversations/:storyId`) in NestJS `ChatController` / `ChatService` if not already present, plus `GET /wallet/transactions` in `WalletController` if not present.
2. Wire `StoryDetailScreen` to fetch real story data from `storiesProvider` / `GET /stories/:id`.
3. Wire `ChatsListScreen` and `HomeScreen` Continue Reading to real backend conversations (`GET /chat/conversations`) with proper loading, empty, and error states.
4. Wire `StoreScreen` transaction history to `GET /wallet/transactions` (keeping `coinPackages` clearly labeled as placeholder store packages without real-money payment).
5. Wire `ChatScreen` to use real story/character data from `storiesProvider` with fallback only if needed for dev previews.
