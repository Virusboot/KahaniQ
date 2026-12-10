import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import {
  AuthoritativeStateSnapshot,
  ObjectiveProgressionService,
  ObjectiveView,
} from './objective-progression.service';

export interface StoryEngineProgressView {
  storyId: string;
  conversationId: string | null;
  currentChapter: { key: string; title: string; description: string } | null;
  currentScene: {
    key: string;
    title: string;
    description: string;
    location: string | null;
    charactersPresent: string[];
  } | null;
  availableBranches: Array<{
    id: string;
    choiceLabel: string;
    toSceneKey: string;
  }>;
  objectives: ObjectiveView[];
  events: Array<{
    eventKey: string;
    title: string;
    description: string;
    sceneKey: string | null;
    turnNumber: number;
  }>;
  isCompleted: boolean;
  ending: {
    key: string;
    title: string;
    summary: string;
    isGoodEnding: boolean;
  } | null;
}

@Injectable()
export class StoryEngineService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly objectiveProgression: ObjectiveProgressionService,
  ) {}

  async ensureStoryInitialized(
    userId: string,
    storyId: string,
    conversationId: string,
  ): Promise<void> {
    await this.objectiveProgression.initializeObjectives(
      userId,
      storyId,
      conversationId,
    );

    const existing = await this.prisma.storyState.findUnique({
      where: {
        userId_storyId_conversationId: { userId, storyId, conversationId },
      },
    });

    if (existing?.currentSceneKey) return;

    const startScene = await this.prisma.storyScene.findFirst({
      where: { storyId },
      orderBy: [{ isStart: 'desc' }, { orderIndex: 'asc' }],
      include: { chapter: true },
    });

    if (!startScene) return;

    await this.prisma.storyState.upsert({
      where: {
        userId_storyId_conversationId: { userId, storyId, conversationId },
      },
      update: {
        currentSceneKey: existing?.currentSceneKey ?? startScene.key,
        currentChapterKey:
          existing?.currentChapterKey ?? startScene.chapter?.key ?? null,
        location: existing?.location ?? startScene.location ?? null,
      },
      create: {
        userId,
        storyId,
        conversationId,
        currentSceneKey: startScene.key,
        currentChapterKey: startScene.chapter?.key ?? null,
        location: startScene.location ?? null,
        clues: [],
        inventory: [],
        objectives: [],
        events: [],
      },
    });
  }

  async recordEvent(
    userId: string,
    storyId: string,
    conversationId: string,
    eventKey: string,
    title: string,
    description = '',
    sceneKey: string | null = null,
    turnNumber = 0,
  ): Promise<void> {
    if (!eventKey.trim()) return;
    await this.prisma.storyEvent.upsert({
      where: {
        userId_storyId_conversationId_eventKey: {
          userId,
          storyId,
          conversationId,
          eventKey: eventKey.trim(),
        },
      },
      update: {},
      create: {
        userId,
        storyId,
        conversationId,
        eventKey: eventKey.trim(),
        title: title.trim() || eventKey.trim(),
        description,
        sceneKey,
        turnNumber,
      },
    });
  }

  async evaluateAndApplyProgression(
    userId: string,
    storyId: string,
    conversationId: string,
    userMessage: string,
    turnNumber: number,
  ): Promise<{
    newlyCompletedObjectives: string[];
    transitionedToScene: string | null;
    triggeredEndingKey: string | null;
  }> {
    await this.ensureStoryInitialized(userId, storyId, conversationId);

    const state = await this.prisma.storyState.findUnique({
      where: {
        userId_storyId_conversationId: { userId, storyId, conversationId },
      },
    });
    if (!state || state.isCompleted) {
      return {
        newlyCompletedObjectives: [],
        transitionedToScene: null,
        triggeredEndingKey: state?.endingKey ?? null,
      };
    }

    const clues = Array.isArray(state.clues)
      ? (state.clues as Array<{ id?: string; title: string; status?: string }>)
      : [];
    const inventory = Array.isArray(state.inventory)
      ? (state.inventory as Array<{
          id: string;
          name: string;
          consumed?: boolean;
        }>)
      : [];

    const dbEvents = await this.prisma.storyEvent.findMany({
      where: { userId, storyId, conversationId },
      select: { eventKey: true },
    });
    const eventKeys = dbEvents.map((e) => e.eventKey);

    const snapshot: AuthoritativeStateSnapshot = {
      location: state.location ?? null,
      clues,
      inventory,
      eventKeys,
    };

    // 1. Evaluate objectives first
    const objResult = await this.objectiveProgression.evaluateObjectives(
      userId,
      storyId,
      conversationId,
      snapshot,
    );

    // 2. Evaluate scene branches from currentSceneKey
    let transitionedToScene: string | null = null;
    let currentSceneKey = state.currentSceneKey;
    if (currentSceneKey) {
      const branches = await this.prisma.storyBranch.findMany({
        where: { storyId, fromSceneKey: currentSceneKey },
      });

      const completedObjSet = new Set(
        objResult.objectives
          .filter((o) => o.status === 'COMPLETED')
          .map((o) => o.key),
      );
      const lowerMsg = userMessage.toLowerCase();
      const trimmedMsg = userMessage.trim();
      const isNonMutating =
        trimmedMsg.endsWith('?') ||
        /\b(what if|imagine|suppose|maybe|i wonder|don't|do not|didn't|did not|never|not)\b/i.test(
          trimmedMsg,
        );

      for (const branch of branches) {
        const cond = (branch.conditionJson ?? {}) as {
          requiredObjectiveKeys?: string[];
          requiredConsumedItemIds?: string[];
          requiredItemIds?: string[];
          requiredClueTitles?: string[];
          matchUserText?: string[];
        };

        const objOk =
          !cond.requiredObjectiveKeys?.length ||
          cond.requiredObjectiveKeys.every((k) => completedObjSet.has(k));
        const consumedOk =
          !cond.requiredConsumedItemIds?.length ||
          cond.requiredConsumedItemIds.every((id) => {
            const needle = id.trim().toLowerCase();
            return inventory.some(
              (i) =>
                i.consumed === true &&
                (i.id.toLowerCase() === needle ||
                  i.id.toLowerCase().startsWith(`${needle}_`)),
            );
          });
        const itemOk =
          !cond.requiredItemIds?.length ||
          cond.requiredItemIds.every((id) => {
            const needle = id.trim().toLowerCase();
            return inventory.some(
              (i) =>
                i.id.toLowerCase() === needle ||
                i.id.toLowerCase().startsWith(`${needle}_`),
            );
          });
        const clueOk =
          !cond.requiredClueTitles?.length ||
          cond.requiredClueTitles.every((t) =>
            clues.some((c) => c.title.toLowerCase() === t.toLowerCase()),
          );
        const textOk =
          !cond.matchUserText?.length ||
          (!isNonMutating &&
            cond.matchUserText.some((phrase) =>
              lowerMsg.includes(phrase.toLowerCase()),
            ));

        if (objOk && consumedOk && itemOk && clueOk && textOk) {
          const targetScene = await this.prisma.storyScene.findUnique({
            where: { storyId_key: { storyId, key: branch.toSceneKey } },
            include: { chapter: true },
          });
          if (targetScene) {
            currentSceneKey = targetScene.key;
            transitionedToScene = targetScene.key;
            await this.prisma.storyState.update({
              where: { id: state.id },
              data: {
                currentSceneKey: targetScene.key,
                currentChapterKey:
                  targetScene.chapter?.key ?? state.currentChapterKey,
                location: targetScene.location ?? state.location,
              },
            });

            const consequence = (branch.consequenceJson ?? {}) as {
              eventKey?: string;
              eventTitle?: string;
            };
            if (consequence.eventKey) {
              await this.recordEvent(
                userId,
                storyId,
                conversationId,
                consequence.eventKey,
                consequence.eventTitle ?? branch.choiceLabel,
                `Branch chosen: ${branch.choiceLabel}`,
                targetScene.key,
                turnNumber,
              );
            }
          }
          break;
        }
      }
    }

    // 3. Evaluate endings
    let triggeredEndingKey: string | null = null;
    const endings = await this.prisma.storyEnding.findMany({
      where: { storyId },
    });
    if (endings.length > 0) {
      const latestEvents = await this.prisma.storyEvent.findMany({
        where: { userId, storyId, conversationId },
        select: { eventKey: true },
      });
      const latestEventSet = new Set(latestEvents.map((e) => e.eventKey));
      const completedObjSet = new Set(
        objResult.objectives
          .filter((o) => o.status === 'COMPLETED')
          .map((o) => o.key),
      );

      for (const ending of endings) {
        const cond = (ending.conditionJson ?? {}) as {
          requiredSceneKey?: string;
          requiredObjectiveKeys?: string[];
          requiredEventKeys?: string[];
        };
        const hasCondition =
          Boolean(cond.requiredSceneKey) ||
          (cond.requiredObjectiveKeys?.length ?? 0) > 0 ||
          (cond.requiredEventKeys?.length ?? 0) > 0;
        if (!hasCondition) continue;

        const sceneOk =
          !cond.requiredSceneKey || currentSceneKey === cond.requiredSceneKey;
        const objOk =
          !cond.requiredObjectiveKeys?.length ||
          cond.requiredObjectiveKeys.every((k) => completedObjSet.has(k));
        const eventOk =
          !cond.requiredEventKeys?.length ||
          cond.requiredEventKeys.every((k) => latestEventSet.has(k));

        if (sceneOk && objOk && eventOk) {
          triggeredEndingKey = ending.key;
          await this.prisma.storyState.update({
            where: { id: state.id },
            data: {
              isCompleted: true,
              endingKey: ending.key,
              completedAt: new Date(),
            },
          });
          break;
        }
      }
    }

    return {
      newlyCompletedObjectives: objResult.newlyCompletedKeys,
      transitionedToScene,
      triggeredEndingKey,
    };
  }

  async selectBranch(
    userId: string,
    storyId: string,
    branchId: string,
  ): Promise<StoryEngineProgressView> {
    const conversation = await this.prisma.conversation.findFirst({
      where: { userId, storyId },
      orderBy: { updatedAt: 'desc' },
    });
    if (!conversation) {
      throw new NotFoundException('Conversation not found for this story');
    }

    const branch = await this.prisma.storyBranch.findFirst({
      where: { id: branchId, storyId },
    });
    if (!branch) {
      throw new NotFoundException('Story branch not found');
    }

    const state = await this.prisma.storyState.findUnique({
      where: {
        userId_storyId_conversationId: {
          userId,
          storyId,
          conversationId: conversation.id,
        },
      },
    });
    if (!state || state.currentSceneKey !== branch.fromSceneKey) {
      throw new BadRequestException(
        'Branch is not available from the current scene',
      );
    }

    const targetScene = await this.prisma.storyScene.findUnique({
      where: { storyId_key: { storyId, key: branch.toSceneKey } },
      include: { chapter: true },
    });
    if (!targetScene) {
      throw new NotFoundException('Target scene not found');
    }

    await this.prisma.storyState.update({
      where: { id: state.id },
      data: {
        currentSceneKey: targetScene.key,
        currentChapterKey: targetScene.chapter?.key ?? state.currentChapterKey,
        location: targetScene.location ?? state.location,
      },
    });

    const consequence = (branch.consequenceJson ?? {}) as {
      eventKey?: string;
      eventTitle?: string;
    };
    await this.recordEvent(
      userId,
      storyId,
      conversation.id,
      consequence.eventKey ?? `branch_${branch.id}`,
      consequence.eventTitle ?? branch.choiceLabel,
      `Selected branch to ${targetScene.title}`,
      targetScene.key,
      0,
    );

    await this.evaluateAndApplyProgression(
      userId,
      storyId,
      conversation.id,
      branch.choiceLabel,
      0,
    );

    return this.getStoryProgress(userId, storyId);
  }

  async getStoryProgress(
    userId: string,
    storyId: string,
  ): Promise<StoryEngineProgressView> {
    const conversation = await this.prisma.conversation.findFirst({
      where: { userId, storyId },
      orderBy: { updatedAt: 'desc' },
    });

    if (!conversation) {
      return {
        storyId,
        conversationId: null,
        currentChapter: null,
        currentScene: null,
        availableBranches: [],
        objectives: [],
        events: [],
        isCompleted: false,
        ending: null,
      };
    }

    await this.ensureStoryInitialized(userId, storyId, conversation.id);

    const state = await this.prisma.storyState.findUnique({
      where: {
        userId_storyId_conversationId: {
          userId,
          storyId,
          conversationId: conversation.id,
        },
      },
    });

    const currentScene = state?.currentSceneKey
      ? await this.prisma.storyScene.findUnique({
          where: { storyId_key: { storyId, key: state.currentSceneKey } },
          include: { chapter: true },
        })
      : null;

    const availableBranches = currentScene
      ? await this.prisma.storyBranch.findMany({
          where: { storyId, fromSceneKey: currentScene.key },
          select: { id: true, choiceLabel: true, toSceneKey: true },
        })
      : [];

    const objectives = await this.objectiveProgression.getObjectives(
      userId,
      storyId,
      conversation.id,
    );

    const events = await this.prisma.storyEvent.findMany({
      where: { userId, storyId, conversationId: conversation.id },
      orderBy: { createdAt: 'asc' },
      select: {
        eventKey: true,
        title: true,
        description: true,
        sceneKey: true,
        turnNumber: true,
      },
    });

    const ending = state?.endingKey
      ? await this.prisma.storyEnding.findUnique({
          where: { storyId_key: { storyId, key: state.endingKey } },
          select: {
            key: true,
            title: true,
            summary: true,
            isGoodEnding: true,
          },
        })
      : null;

    return {
      storyId,
      conversationId: conversation.id,
      currentChapter: currentScene?.chapter
        ? {
            key: currentScene.chapter.key,
            title: currentScene.chapter.title,
            description: currentScene.chapter.description,
          }
        : null,
      currentScene: currentScene
        ? {
            key: currentScene.key,
            title: currentScene.title,
            description: currentScene.description,
            location: currentScene.location,
            charactersPresent: currentScene.charactersPresent,
          }
        : null,
      availableBranches,
      objectives,
      events,
      isCompleted: state?.isCompleted ?? false,
      ending,
    };
  }
}
