import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class MemoryService {
  constructor(private readonly prisma: PrismaService) {}

  async listForStory(userId: string, storyId: string) {
    return this.prisma.memoryFact.findMany({
      where: { userId, storyId },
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
    const candidates: Array<{ fact: string; importance: number }> = [];
    const nameMatch = userMessage.match(/\bmy name is ([A-Za-z]{2,24})\b/i);
    if (nameMatch) {
      candidates.push({ fact: `User's name is ${nameMatch[1]}`, importance: 3 });
    }
    const likeMatch = userMessage.match(/\bi (?:love|like|prefer) ([^.!?]{3,50})/i);
    if (likeMatch) {
      candidates.push({
        fact: `User likes ${likeMatch[1].trim()}`,
        importance: 2,
      });
    }
    const promiseMatch = userMessage.match(/\bi promise ([^.!?]{3,60})/i);
    if (promiseMatch) {
      candidates.push({
        fact: `User promised: ${promiseMatch[1].trim()}`,
        importance: 3,
      });
    }

    for (const item of candidates) {
      const existing = await this.prisma.memoryFact.findFirst({
        where: { userId, storyId, fact: item.fact },
      });
      if (!existing) {
        await this.prisma.memoryFact.create({
          data: {
            userId,
            storyId,
            conversationId,
            fact: item.fact,
            importance: item.importance,
          },
        });
      }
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
