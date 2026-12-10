-- AlterTable
ALTER TABLE "StoryState" ADD COLUMN     "completedAt" TIMESTAMP(3),
ADD COLUMN     "currentChapterKey" TEXT,
ADD COLUMN     "currentSceneKey" TEXT,
ADD COLUMN     "endingKey" TEXT,
ADD COLUMN     "isCompleted" BOOLEAN NOT NULL DEFAULT false;

-- CreateTable
CREATE TABLE "StoryChapter" (
    "id" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "key" TEXT NOT NULL,
    "orderIndex" INTEGER NOT NULL DEFAULT 0,
    "title" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "StoryChapter_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "StoryScene" (
    "id" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "chapterId" TEXT,
    "key" TEXT NOT NULL,
    "orderIndex" INTEGER NOT NULL DEFAULT 0,
    "title" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "location" TEXT,
    "charactersPresent" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "entryConditions" JSONB NOT NULL DEFAULT '{}',
    "exitConditions" JSONB NOT NULL DEFAULT '{}',
    "isStart" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "StoryScene_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "StoryBranch" (
    "id" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "fromSceneKey" TEXT NOT NULL,
    "toSceneKey" TEXT NOT NULL,
    "choiceLabel" TEXT NOT NULL,
    "conditionJson" JSONB NOT NULL DEFAULT '{}',
    "consequenceJson" JSONB NOT NULL DEFAULT '{}',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "StoryBranch_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "StoryEvent" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "conversationId" TEXT NOT NULL,
    "eventKey" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "sceneKey" TEXT,
    "turnNumber" INTEGER NOT NULL DEFAULT 0,
    "metadata" JSONB NOT NULL DEFAULT '{}',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "StoryEvent_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ObjectiveDefinition" (
    "id" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "key" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "type" TEXT NOT NULL DEFAULT 'PRIMARY',
    "dependsOnKeys" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "completionRules" JSONB NOT NULL DEFAULT '{}',
    "orderIndex" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ObjectiveDefinition_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ObjectiveProgress" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "conversationId" TEXT NOT NULL,
    "objectiveId" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'LOCKED',
    "progress" INTEGER NOT NULL DEFAULT 0,
    "maxProgress" INTEGER NOT NULL DEFAULT 1,
    "completedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ObjectiveProgress_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "StoryEnding" (
    "id" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "key" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "summary" TEXT NOT NULL,
    "conditionJson" JSONB NOT NULL DEFAULT '{}',
    "isGoodEnding" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "StoryEnding_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "StoryChapter_storyId_orderIndex_idx" ON "StoryChapter"("storyId", "orderIndex");

-- CreateIndex
CREATE UNIQUE INDEX "StoryChapter_storyId_key_key" ON "StoryChapter"("storyId", "key");

-- CreateIndex
CREATE INDEX "StoryScene_storyId_orderIndex_idx" ON "StoryScene"("storyId", "orderIndex");

-- CreateIndex
CREATE UNIQUE INDEX "StoryScene_storyId_key_key" ON "StoryScene"("storyId", "key");

-- CreateIndex
CREATE INDEX "StoryBranch_storyId_fromSceneKey_idx" ON "StoryBranch"("storyId", "fromSceneKey");

-- CreateIndex
CREATE INDEX "StoryEvent_userId_storyId_conversationId_idx" ON "StoryEvent"("userId", "storyId", "conversationId");

-- CreateIndex
CREATE UNIQUE INDEX "StoryEvent_userId_storyId_conversationId_eventKey_key" ON "StoryEvent"("userId", "storyId", "conversationId", "eventKey");

-- CreateIndex
CREATE INDEX "ObjectiveDefinition_storyId_orderIndex_idx" ON "ObjectiveDefinition"("storyId", "orderIndex");

-- CreateIndex
CREATE UNIQUE INDEX "ObjectiveDefinition_storyId_key_key" ON "ObjectiveDefinition"("storyId", "key");

-- CreateIndex
CREATE INDEX "ObjectiveProgress_userId_storyId_conversationId_idx" ON "ObjectiveProgress"("userId", "storyId", "conversationId");

-- CreateIndex
CREATE UNIQUE INDEX "ObjectiveProgress_userId_storyId_conversationId_objectiveId_key" ON "ObjectiveProgress"("userId", "storyId", "conversationId", "objectiveId");

-- CreateIndex
CREATE UNIQUE INDEX "StoryEnding_storyId_key_key" ON "StoryEnding"("storyId", "key");

-- AddForeignKey
ALTER TABLE "StoryChapter" ADD CONSTRAINT "StoryChapter_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StoryScene" ADD CONSTRAINT "StoryScene_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StoryScene" ADD CONSTRAINT "StoryScene_chapterId_fkey" FOREIGN KEY ("chapterId") REFERENCES "StoryChapter"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StoryBranch" ADD CONSTRAINT "StoryBranch_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StoryEvent" ADD CONSTRAINT "StoryEvent_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ObjectiveDefinition" ADD CONSTRAINT "ObjectiveDefinition_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ObjectiveProgress" ADD CONSTRAINT "ObjectiveProgress_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ObjectiveProgress" ADD CONSTRAINT "ObjectiveProgress_objectiveId_fkey" FOREIGN KEY ("objectiveId") REFERENCES "ObjectiveDefinition"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StoryEnding" ADD CONSTRAINT "StoryEnding_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;
