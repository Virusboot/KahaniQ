import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class MemoryService {
  constructor(private readonly prisma: PrismaService) {}

  async listForStory(userId: string, storyId: string) {
    return this.prisma.memoryFact.findMany({
      where: { userId, storyId, isSuperseded: false },
      orderBy: [{ importance: 'desc' }, { createdAt: 'desc' }],
      take: 25,
    });
  }

  /**
   * Extracts explicit user facts (name, preferences, promises) without inventing details.
   * Deduplicates against existing facts for (userId, storyId).
   */
  async extractAndStoreFacts(
    userId: string,
    storyId: string,
    conversationId: string,
    userMessage: string,
  ): Promise<void> {
    const trimmed = userMessage.trim();
    const isNonMutating =
      trimmed.endsWith('?') ||
      /\b(what if|agar|shayad|suppose|maybe)\b/i.test(trimmed);
    if (isNonMutating) return;

    const candidates: Array<{
      fact: string;
      importance: number;
      category: string;
      confidence: number;
      supersedePrefix?: string;
    }> = [];
    const nameMatch =
      userMessage.match(/\bmy name is ([A-Za-z]{2,24})\b/i) ??
      userMessage.match(/\bmera naam ([A-Za-z]{2,24})(?:\s+hai)?\b/i) ??
      userMessage.match(/मेरा नाम ([^\s,.!?।]{2,24})\s+है/);
    if (nameMatch) {
      candidates.push({
        fact: `User's name is ${nameMatch[1]}`,
        importance: 90,
        category: 'SEMANTIC',
        confidence: 100,
        supersedePrefix: "User's name is ",
      });
    }
    const likeMatch = userMessage.match(/\bi (?:love|like|prefer) ([^.!?]{3,50})/i);
    if (likeMatch) {
      candidates.push({
        fact: `User likes ${likeMatch[1].trim()}`,
        importance: 70,
        category: 'SEMANTIC',
        confidence: 95,
      });
    }
    const hiDislikeMatch = userMessage.match(
      /\bmujhe\s+([A-Za-z\s]{2,40}?)\s+pasand\s+nahi\s+hai\b/i,
    );
    if (hiDislikeMatch) {
      candidates.push({
        fact: `Dislike: ${hiDislikeMatch[1].trim()}`,
        importance: 70,
        category: 'SEMANTIC',
        confidence: 95,
      });
    } else {
      const hiLikeMatch = userMessage.match(
        /\bmujhe\s+([A-Za-z\s]{2,40}?)\s+(?:bahut\s+)?pasand\s+hai\b/i,
      );
      if (hiLikeMatch) {
        candidates.push({
          fact: `Favourite: ${hiLikeMatch[1].trim()}`,
          importance: 75,
          category: 'SEMANTIC',
          confidence: 95,
          supersedePrefix: 'Favourite: ',
        });
      }
    }
    const hiCityMatch = userMessage.match(
      /\bmain\s+([A-Za-z]{2,30})\s+mein\s+reht[aei]\s+(?:hoon|hain)\b/i,
    );
    if (hiCityMatch) {
      candidates.push({
        fact: `City: ${hiCityMatch[1].trim()}`,
        importance: 80,
        category: 'SEMANTIC',
        confidence: 95,
        supersedePrefix: 'City: ',
      });
    }
    const promiseMatch = userMessage.match(/\bi promise ([^.!?]{3,60})/i);
    if (promiseMatch) {
      candidates.push({
        fact: `User promised: ${promiseMatch[1].trim()}`,
        importance: 85,
        category: 'RELATIONSHIP',
        confidence: 95,
      });
    }

    for (const item of candidates) {
      if (item.supersedePrefix) {
        await this.prisma.memoryFact.updateMany({
          where: {
            userId,
            storyId,
            isSuperseded: false,
            fact: { startsWith: item.supersedePrefix },
            NOT: { fact: item.fact },
          },
          data: { isSuperseded: true },
        });
      }
      const existing = await this.prisma.memoryFact.findFirst({
        where: { userId, storyId, fact: item.fact, isSuperseded: false },
      });
      if (!existing) {
        await this.prisma.memoryFact.create({
          data: {
            userId,
            storyId,
            conversationId,
            fact: item.fact,
            importance: item.importance,
            category: item.category,
            confidence: item.confidence,
          },
        });
      }
    }
  }

  async recordEmotionalMemory(
    userId: string,
    storyId: string,
    conversationId: string,
    characterId: string,
    emotionTag: string,
    fact: string,
    importance = 85,
  ): Promise<void> {
    const existing = await this.prisma.memoryFact.findFirst({
      where: { userId, storyId, fact, isSuperseded: false },
    });
    if (!existing) {
      await this.prisma.memoryFact.create({
        data: {
          userId,
          storyId,
          conversationId,
          characterId,
          emotionTag,
          category: 'EMOTIONAL',
          fact,
          importance,
          confidence: 90,
        },
      });
    }
  }

  async updateFact(userId: string, memoryId: string, fact: string) {
    const existing = await this.prisma.memoryFact.findFirst({
      where: { id: memoryId, userId },
    });
    if (!existing) {
      throw new NotFoundException('Memory not found');
    }
    return this.prisma.memoryFact.update({
      where: { id: memoryId },
      data: { fact },
    });
  }

  async deleteFact(userId: string, memoryId: string) {
    const existing = await this.prisma.memoryFact.findFirst({
      where: { id: memoryId, userId },
    });
    if (!existing) {
      throw new NotFoundException('Memory not found');
    }
    await this.prisma.memoryFact.delete({ where: { id: memoryId } });
    return { deleted: true };
  }
}
