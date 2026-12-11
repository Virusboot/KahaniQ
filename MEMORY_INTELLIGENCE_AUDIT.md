# KAHANIQ — Memory Intelligence Audit (Phase 5)

**Baseline Commit**: `5db3cc5` on `main`

## 1. What Already Works
- `MemoryFact` and `MemorySummary` models in PostgreSQL via Prisma, scoped by `userId` and `storyId`.
- Deterministic English, Hindi (Devanagari), and Hinglish fact extraction (`User's name is ...`, `Favourite: ...`, `Dislike: ...`, `City: ...`, `User promised: ...`) with question/hypothetical guards.
- `GET /memories/:storyId`, `PATCH /memories/:memoryId`, `DELETE /memories/:memoryId` with strict `userId` ownership checks.

## 2. Gaps & Planned Upgrades
1. **Memory Categories & Confidence**: `MemoryFact` lacks `category` (`SEMANTIC | EPISODIC | EMOTIONAL | RELATIONSHIP | NARRATIVE`), `confidence` (0–100), `characterId`, `emotionTag`, and `isSuperseded`.
2. **Correction / Contradiction Handling**: Updating a name, city, or preference previously left older facts active alongside the new one.
3. **Emotional Memory Integration**: `EmotionEngineService` triggers (`conflict_or_betrayal`, `apology`, `kindness_or_gift`) are not yet persisted as `EMOTIONAL` memories.
