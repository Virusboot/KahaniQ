-- CreateTable
CREATE TABLE "StoryState" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "storyId" TEXT NOT NULL,
    "conversationId" TEXT NOT NULL,
    "location" TEXT,
    "clues" JSONB NOT NULL DEFAULT '[]',
    "inventory" JSONB NOT NULL DEFAULT '[]',
    "objectives" JSONB NOT NULL DEFAULT '[]',
    "events" JSONB NOT NULL DEFAULT '[]',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "StoryState_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "StoryState_userId_storyId_idx" ON "StoryState"("userId", "storyId");

-- CreateIndex
CREATE UNIQUE INDEX "StoryState_userId_storyId_conversationId_key" ON "StoryState"("userId", "storyId", "conversationId");

-- AddForeignKey
ALTER TABLE "StoryState" ADD CONSTRAINT "StoryState_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StoryState" ADD CONSTRAINT "StoryState_storyId_fkey" FOREIGN KEY ("storyId") REFERENCES "Story"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StoryState" ADD CONSTRAINT "StoryState_conversationId_fkey" FOREIGN KEY ("conversationId") REFERENCES "Conversation"("id") ON DELETE CASCADE ON UPDATE CASCADE;
