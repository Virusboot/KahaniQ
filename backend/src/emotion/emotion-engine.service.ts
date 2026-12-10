import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export const SUPPORTED_EMOTIONS = [
  'happiness',
  'sadness',
  'anger',
  'jealousy',
  'embarrassment',
  'curiosity',
  'nervousness',
  'excitement',
  'disappointment',
  'confusion',
  'fear',
  'vulnerability',
  'affection',
  'suspicion',
  'frustration',
  'calmness',
  'loneliness',
  'guilt',
  'gratitude',
  'resentment',
  'pride',
  'relief',
  'hope',
  'shame',
  'attraction',
] as const;

export type EmotionMap = Record<string, number>;

@Injectable()
export class EmotionEngineService {
  constructor(private readonly prisma: PrismaService) {}

  private clamp(v: number): number {
    return Math.max(0, Math.min(100, Math.round(v)));
  }

  async getOrCreate(
    userId: string,
    storyId: string,
    characterId: string,
  ): Promise<{ emotions: EmotionMap; dominantEmotions: string[] }> {
    const existing = await this.prisma.emotionState.findUnique({
      where: {
        userId_storyId_characterId: { userId, storyId, characterId },
      },
    });
    if (existing) {
      return {
        emotions: (existing.emotions as EmotionMap) ?? { curiosity: 30, calmness: 40 },
        dominantEmotions: existing.dominantEmotions ?? ['calmness', 'curiosity'],
      };
    }
    const initial: EmotionMap = { curiosity: 30, calmness: 40 };
    await this.prisma.emotionState.create({
      data: {
        userId,
        storyId,
        characterId,
        emotions: initial,
        dominantEmotions: ['calmness', 'curiosity'],
      },
    });
    return { emotions: initial, dominantEmotions: ['calmness', 'curiosity'] };
  }

  computeNextEmotions(current: EmotionMap, userMessage: string): {
    emotions: EmotionMap;
    dominantEmotions: string[];
    trigger: string;
  } {
    const next: EmotionMap = { ...current };
    const lower = userMessage.toLowerCase();
    let trigger = 'neutral_interaction';

    const applyDelta = (key: string, delta: number) => {
      next[key] = this.clamp((next[key] ?? 0) + delta);
    };

    if (/\b(sorry|maaf|apologize|galti|forgive)\b/i.test(lower)) {
      trigger = 'apology';
      applyDelta('anger', -15);
      applyDelta('resentment', -10);
      applyDelta('relief', 15);
      applyDelta('hope', 10);
    } else if (/\b(betray|cheat|lie|jhoot|dhokha|hate|stupid|idiot|bakwas)\b/i.test(lower)) {
      trigger = 'conflict_or_betrayal';
      applyDelta('anger', 25);
      applyDelta('resentment', 20);
      applyDelta('suspicion', 20);
      applyDelta('sadness', 15);
      applyDelta('happiness', -15);
    } else if (/\b(gift|necklace|thank|shukriya|help|madad|kind|care)\b/i.test(lower)) {
      trigger = 'kindness_or_gift';
      applyDelta('gratitude', 20);
      applyDelta('happiness', 15);
      applyDelta('affection', 10);
      applyDelta('calmness', 10);
    } else {
      // Gentle decay on temporary emotions during neutral turns
      if ((next.embarrassment ?? 0) > 0) applyDelta('embarrassment', -5);
      if ((next.frustration ?? 0) > 0) applyDelta('frustration', -5);
      applyDelta('curiosity', 5);
    }

    const dominantEmotions = Object.entries(next)
      .filter(([, val]) => val > 0)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 3)
      .map(([k]) => k);

    return { emotions: next, dominantEmotions, trigger };
  }

  async evaluateAndPersist(
    userId: string,
    storyId: string,
    characterId: string,
    userMessage: string,
  ): Promise<{ emotions: EmotionMap; dominantEmotions: string[] }> {
    const current = await this.getOrCreate(userId, storyId, characterId);
    const { emotions, dominantEmotions, trigger } = this.computeNextEmotions(
      current.emotions,
      userMessage,
    );

    await this.prisma.emotionState.upsert({
      where: {
        userId_storyId_characterId: { userId, storyId, characterId },
      },
      update: { emotions, dominantEmotions, lastTrigger: trigger },
      create: {
        userId,
        storyId,
        characterId,
        emotions,
        dominantEmotions,
        lastTrigger: trigger,
      },
    });

    return { emotions, dominantEmotions };
  }
}
