import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export interface ProposedStateUpdates {
  location?: string;
  newClues?: Array<{ id: string; title: string }>;
  acquiredItems?: Array<{ id: string; name: string }>;
  consumedItemIds?: string[];
  newObjectives?: Array<{ id: string; title: string }>;
  completedObjectiveIds?: string[];
  newEvents?: Array<{ id: string; description: string }>;
}

@Injectable()
export class StoryStateService {
  constructor(private readonly prisma: PrismaService) {}

  async getState(userId: string, storyId: string) {
    const conv = await this.prisma.conversation.findUnique({
      where: { userId_storyId: { userId, storyId } },
    });
    if (!conv) {
      return {
        location: null,
        clues: [],
        inventory: [],
        objectives: [],
        events: [],
      };
    }

    const state = await this.prisma.storyState.findUnique({
      where: {
        userId_storyId_conversationId: {
          userId,
          storyId,
          conversationId: conv.id,
        },
      },
    });

    if (!state) {
      return {
        location: null,
        clues: [],
        inventory: [],
        objectives: [],
        events: [],
      };
    }

    return {
      location: state.location,
      clues: state.clues,
      inventory: state.inventory,
      objectives: state.objectives,
      events: state.events,
    };
  }

  /**
   * Validates AI-proposed state updates against strict allowlists,
   * prevents duplicates, and blocks invalid state regressions.
   */
  async applyValidatedUpdates(
    userId: string,
    storyId: string,
    conversationId: string,
    proposed?: ProposedStateUpdates,
  ) {
    if (!proposed || typeof proposed !== 'object') return;

    const existing = await this.prisma.storyState.findUnique({
      where: {
        userId_storyId_conversationId: { userId, storyId, conversationId },
      },
    });

    const clues = Array.isArray(existing?.clues)
      ? [...(existing!.clues as Array<Record<string, unknown>>)]
      : [];
    const inventory = Array.isArray(existing?.inventory)
      ? [...(existing!.inventory as Array<Record<string, unknown>>)]
      : [];
    const objectives = Array.isArray(existing?.objectives)
      ? [...(existing!.objectives as Array<Record<string, unknown>>)]
      : [];
    const events = Array.isArray(existing?.events)
      ? [...(existing!.events as Array<Record<string, unknown>>)]
      : [];

    const rawLoc =
      typeof proposed.location === 'string' ? proposed.location.trim() : '';
    const isValidLoc =
      rawLoc.length > 0 &&
      !/^(unknown|null|none|n\/a|optional)$/i.test(rawLoc);
    const nextLocation = isValidLoc
      ? rawLoc.slice(0, 120)
      : existing?.location ?? null;

    if (Array.isArray(proposed.newClues)) {
      for (const c of proposed.newClues) {
        if (
          c &&
          typeof c.id === 'string' &&
          typeof c.title === 'string'
        ) {
          const normTitle = c.title.trim().toLowerCase();
          const alreadyExists = clues.some(
            (x) =>
              x.id === c.id ||
              (typeof x.title === 'string' &&
                x.title.trim().toLowerCase() === normTitle),
          );
          if (!alreadyExists) {
            clues.push({
              id: c.id,
              title: c.title.trim(),
              status: 'discovered',
              ...(nextLocation ? { location: nextLocation } : {}),
            });
          }
        }
      }
    }

    if (Array.isArray(proposed.acquiredItems)) {
      for (const item of proposed.acquiredItems) {
        if (
          item &&
          typeof item.id === 'string' &&
          typeof item.name === 'string'
        ) {
          const normName = item.name.trim().toLowerCase();
          const alreadyExists = inventory.some(
            (x) =>
              x.id === item.id ||
              (typeof x.name === 'string' &&
                x.name.trim().toLowerCase() === normName),
          );
          if (!alreadyExists) {
            inventory.push({
              id: item.id,
              name: item.name.trim(),
              consumed: false,
            });
          }
        }
      }
    }

    if (Array.isArray(proposed.consumedItemIds)) {
      for (const itemId of proposed.consumedItemIds) {
        const target = inventory.find((x) => x.id === itemId);
        if (target && target.consumed === false) {
          target.consumed = true;
        }
      }
    }

    if (Array.isArray(proposed.newObjectives)) {
      for (const obj of proposed.newObjectives) {
        if (
          obj &&
          typeof obj.id === 'string' &&
          typeof obj.title === 'string' &&
          !objectives.some((x) => x.id === obj.id)
        ) {
          objectives.push({ id: obj.id, title: obj.title, status: 'active' });
        }
      }
    }

    if (Array.isArray(proposed.completedObjectiveIds)) {
      for (const objId of proposed.completedObjectiveIds) {
        const target = objectives.find((x) => x.id === objId);
        if (target && target.status === 'active') {
          target.status = 'completed';
        }
      }
    }

    if (Array.isArray(proposed.newEvents)) {
      for (const ev of proposed.newEvents) {
        if (
          ev &&
          typeof ev.id === 'string' &&
          typeof ev.description === 'string' &&
          !events.some((x) => x.id === ev.id)
        ) {
          events.push({ id: ev.id, description: ev.description });
        }
      }
    }

    await this.prisma.storyState.upsert({
      where: {
        userId_storyId_conversationId: { userId, storyId, conversationId },
      },
      update: {
        location: nextLocation,
        clues: clues as object[],
        inventory: inventory as object[],
        objectives: objectives as object[],
        events: events.slice(-20) as object[],
      },
      create: {
        userId,
        storyId,
        conversationId,
        location: nextLocation,
        clues: clues as object[],
        inventory: inventory as object[],
        objectives: objectives as object[],
        events: events.slice(-20) as object[],
      },
    });
  }
}
