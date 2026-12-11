import { BadRequestException, Injectable } from '@nestjs/common';
import { AiRouterService } from '../ai/ai-router.service';
import { EmotionEngineService } from '../emotion/emotion-engine.service';
import { MemoryService } from '../memory/memory.service';
import { PrismaService } from '../prisma/prisma.service';
import { StoryEngineService } from '../story-engine/story-engine.service';
import { StoryStateService } from '../story-state/story-state.service';
import { WalletService } from '../wallet/wallet.service';

@Injectable()
export class ChatService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly wallet: WalletService,
    private readonly ai: AiRouterService,
    private readonly memory: MemoryService,
    private readonly storyState: StoryStateService,
    private readonly storyEngine: StoryEngineService,
    private readonly emotionEngine: EmotionEngineService,
  ) {}

  async sendMessage(params: {
    userId: string;
    storyId: string;
    messageText: string;
    idempotencyKey: string;
    coinCost: number;
  }) {
    const { userId, storyId, messageText, idempotencyKey, coinCost } = params;

    const story = await this.prisma.story.findUniqueOrThrow({
      where: { id: storyId },
      include: { characters: true },
    });
    const character = story.characters[0];
    if (!character) {
      throw new BadRequestException('Story has no characters configured');
    }

    const conversation = await this.prisma.conversation.upsert({
      where: { userId_storyId: { userId, storyId } },
      update: {},
      create: { userId, storyId, characterId: character.id },
    });

    await this.wallet.debitCoins(
      userId,
      coinCost,
      `debit:${idempotencyKey}`,
      `Chat turn in ${story.title}`,
    );

    try {
      const recent = await this.prisma.message.findMany({
        where: { conversationId: conversation.id },
        orderBy: { createdAt: 'desc' },
        take: 10,
      });

      const facts = await this.prisma.memoryFact.findMany({
        where: { userId, storyId },
        orderBy: { importance: 'desc' },
        take: 8,
      });

      const summary = await this.prisma.memorySummary.findFirst({
        where: { userId, storyId, conversationId: conversation.id },
        orderBy: { updatedAt: 'desc' },
      });

      const relationship = await this.prisma.relationshipState.upsert({
        where: {
          userId_storyId_characterId: {
            userId,
            storyId,
            characterId: character.id,
          },
        },
        update: {},
        create: {
          userId,
          storyId,
          characterId: character.id,
          affinity: 0,
          trust: 0,
          mood: 'curious',
        },
      });

      const currentStoryState = await this.storyState.getState(userId, storyId);

      const emotionSnapshot = await this.emotionEngine.evaluateAndPersist(
        userId,
        storyId,
        character.id,
        messageText,
      );

      const aiTurn = await this.ai.generateTurn({
        characterName: character.name,
        personality: character.personality,
        speakingStyle: character.speakingStyle,
        scenario: character.scenario,
        language: story.language,
        memoryFacts: facts.map((f) => f.fact),
        sceneSummary: summary?.summary,
        relationshipState: {
          affinity: relationship.affinity,
          trust: relationship.trust,
          mood: relationship.mood,
        },
        emotionState: emotionSnapshot,
        storyState: currentStoryState,
        recentMessages: recent.reverse().map((m) => ({
          role: m.isUser ? 'user' : 'assistant',
          content: [m.narration, m.dialogue].filter(Boolean).join('\n'),
        })),
        userMessage: messageText,
      });

      await this.prisma.message.createMany({
        data: [
          {
            conversationId: conversation.id,
            isUser: true,
            dialogue: messageText,
          },
          {
            conversationId: conversation.id,
            isUser: false,
            narration: aiTurn.narration,
            dialogue: aiTurn.dialogue,
          },
        ],
      });

      await this.memory.extractAndStoreFacts(
        userId,
        storyId,
        conversation.id,
        messageText,
      );

      if (aiTurn.narration) {
        const existingSummary = await this.prisma.memorySummary.findFirst({
          where: { userId, storyId, conversationId: conversation.id },
        });
        const merged = existingSummary
          ? [existingSummary.summary, aiTurn.narration]
              .filter((s, i, arr) => s && arr.indexOf(s) === i)
              .join(' ')
              .slice(-800)
          : aiTurn.narration.slice(0, 800);

        if (existingSummary) {
          await this.prisma.memorySummary.update({
            where: { id: existingSummary.id },
            data: { summary: merged },
          });
        } else {
          await this.prisma.memorySummary.create({
            data: {
              userId,
              storyId,
              conversationId: conversation.id,
              summary: merged,
            },
          });
        }
      }

      // Controlled bounded relationship update
      const lowerMsg = messageText.toLowerCase();
      const isNegative = /\b(hate|stupid|leave|lie|angry|shut up)\b/.test(lowerMsg);
      const isPositive = /\b(thank|help|please|trust|friend|promise|sorry)\b/.test(lowerMsg);
      const affinityDelta = isNegative ? -3 : isPositive ? 3 : 1;
      const trustDelta = isNegative ? -2 : isPositive ? 2 : 0;
      const nextAffinity = Math.max(0, Math.min(100, relationship.affinity + affinityDelta));
      const nextTrust = Math.max(0, Math.min(100, relationship.trust + trustDelta));
      const nextMood = isNegative
        ? 'guarded'
        : nextAffinity >= 25
            ? 'warm'
            : 'curious';

      await this.prisma.relationshipState.update({
        where: { id: relationship.id },
        data: {
          affinity: nextAffinity,
          trust: nextTrust,
          mood: nextMood,
        },
      });

      const nonMutating = this.isNonMutatingIntent(messageText);
      if (!nonMutating) {
        const deterministicUpdates = this.extractExplicitActionUpdates(
          messageText,
          currentStoryState.inventory as Array<{
            id: string;
            name: string;
            consumed?: boolean;
          }>,
        );

        await this.storyState.applyValidatedUpdates(
          userId,
          storyId,
          conversation.id,
          {
            ...aiTurn.stateUpdates,
            acquiredItems: [
              ...(aiTurn.stateUpdates?.acquiredItems ?? []),
              ...(deterministicUpdates.acquiredItems ?? []),
            ],
            consumedItemIds: [
              ...(aiTurn.stateUpdates?.consumedItemIds ?? []),
              ...(deterministicUpdates.consumedItemIds ?? []),
            ],
          },
        );
      }

      const progression = await this.storyEngine.evaluateAndApplyProgression(
        userId,
        storyId,
        conversation.id,
        messageText,
        0,
      );

      return {
        ...aiTurn,
        storyProgression: progression,
      };
    } catch (error) {
      await this.wallet.refundCoins(
        userId,
        coinCost,
        `refund:${idempotencyKey}`,
        `Refund for failed AI turn in ${story.title}`,
      );
      throw error;
    }
  }

  private isNonMutatingIntent(messageText: string): boolean {
    const trimmed = messageText.trim();
    return (
      trimmed.endsWith('?') ||
      /\b(what if|imagine|suppose|maybe|i wonder|don't|do not|didn't|did not|never)\b/i.test(
        trimmed,
      )
    );
  }

  private extractExplicitActionUpdates(
    messageText: string,
    inventory: Array<{ id: string; name: string; consumed?: boolean }>,
  ) {
    const acquiredItems: Array<{ id: string; name: string }> = [];
    const consumedItemIds: string[] = [];

    const trimmed = messageText.trim();
    const isQuestionOrNegated =
      trimmed.endsWith('?') ||
      /\b(don't|do not|never|not|what if|could i|should i|would i)\b/i.test(
        trimmed,
      );
    if (isQuestionOrNegated) {
      return { acquiredItems, consumedItemIds };
    }

    const takeMatch = messageText.match(
      /\b(?:take|pick up|grab)\s+(?:the\s+)?([a-z][a-z\s,]{2,60}?)(?:[.!?]|$)/i,
    );
    if (takeMatch) {
      const parts = takeMatch[1]
        .split(/\s+and\s+|,/i)
        .map((p) =>
          p
            .replace(/^the\s+/i, '')
            .replace(/\s+(?:from|in|on|inside|under|near)\s+.*$/i, '')
            .trim(),
        )
        .filter((p) => p.length >= 2);
      for (const name of parts) {
        const id = name.toLowerCase().replace(/\s+/g, '_');
        acquiredItems.push({ id, name });
      }
    }

    const useMatch = messageText.match(
      /\b(?:use|unlock .* with)\s+(?:the\s+)?([a-z][a-z\s]{2,30}?)(?:\s+to\b|[.!?,]|$)/i,
    );
    if (useMatch) {
      const targetName = useMatch[1].trim().toLowerCase();
      const targetId = targetName.replace(/\s+/g, '_');
      for (const item of inventory) {
        const itemName = item.name.toLowerCase();
        const itemId = item.id.toLowerCase();
        if (
          !item.consumed &&
          (itemName === targetName ||
            itemName.startsWith(`${targetName} `) ||
            itemId === targetId ||
            itemId.startsWith(`${targetId}_`))
        ) {
          consumedItemIds.push(item.id);
        }
      }
    }

    return { acquiredItems, consumedItemIds };
  }
}
