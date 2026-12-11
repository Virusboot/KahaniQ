-- AlterTable
ALTER TABLE "MemoryFact" ADD COLUMN     "category" TEXT NOT NULL DEFAULT 'SEMANTIC',
ADD COLUMN     "characterId" TEXT,
ADD COLUMN     "confidence" INTEGER NOT NULL DEFAULT 100,
ADD COLUMN     "emotionTag" TEXT,
ADD COLUMN     "isSuperseded" BOOLEAN NOT NULL DEFAULT false,
ALTER COLUMN "importance" SET DEFAULT 50;
