-- CreateTable
CREATE TABLE "EmotionState" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "characterId" TEXT NOT NULL,
    "emotions" JSONB NOT NULL DEFAULT '{}',
    "dominantEmotions" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "lastTrigger" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "EmotionState_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "CharacterRelationship" (
    "id" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "fromCharacterId" TEXT NOT NULL,
    "toCharacterId" TEXT NOT NULL,
    "trust" INTEGER NOT NULL DEFAULT 50,
    "respect" INTEGER NOT NULL DEFAULT 50,
    "rivalry" INTEGER NOT NULL DEFAULT 0,
    "friendship" INTEGER NOT NULL DEFAULT 50,
    "resentment" INTEGER NOT NULL DEFAULT 0,
    "notes" TEXT NOT NULL DEFAULT '',
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "CharacterRelationship_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "EmotionState_userId_storyId_idx" ON "EmotionState"("userId", "storyId");

-- CreateIndex
CREATE UNIQUE INDEX "EmotionState_userId_storyId_characterId_key" ON "EmotionState"("userId", "storyId", "characterId");

-- CreateIndex
CREATE INDEX "CharacterRelationship_storyId_idx" ON "CharacterRelationship"("storyId");

-- CreateIndex
CREATE UNIQUE INDEX "CharacterRelationship_storyId_fromCharacterId_toCharacterId_key" ON "CharacterRelationship"("storyId", "fromCharacterId", "toCharacterId");
