import { BadRequestException, Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export type PromiseStatus = 'ACTIVE' | 'FULFILLED' | 'BROKEN' | 'CANCELLED';
export type ConflictStatus = 'ACTIVE' | 'RESOLVED';

export interface InventoryItemRecord {
  id: string;
  name: string;
  consumed?: boolean;
  owner?: string;
}

@Injectable()
export class StoryContinuityService {
  constructor(private readonly prisma: PrismaService) {}

  async transferObjectToCharacter(
    userId: string,
    storyId: string,
    conversationId: string,
    itemId: string,
    targetCharacter: string,
  ): Promise<InventoryItemRecord[]> {
    const state = await this.prisma.storyState.findUnique({
      where: {
        userId_storyId_conversationId: { userId, storyId, conversationId },
      },
    });
    if (!state) {
      throw new BadRequestException('StoryState not found');
    }

    const inventory = Array.isArray(state.inventory)
      ? ([...state.inventory] as unknown as InventoryItemRecord[])
      : [];

    const idx = inventory.findIndex(
      (i) => i.id.toLowerCase() === itemId.toLowerCase() && !i.consumed,
    );
    if (idx === -1) {
      throw new BadRequestException(`Item "${itemId}" is unavailable`);
    }

    inventory[idx] = { ...inventory[idx], owner: targetCharacter };

    await this.prisma.storyState.update({
      where: { id: state.id },
      data: { inventory: inventory as any },
    });

    await this.prisma.storyEvent.upsert({
      where: {
        userId_storyId_conversationId_eventKey: {
          userId,
          storyId,
          conversationId,
          eventKey: `transfer_${itemId}_${targetCharacter.toLowerCase()}`,
        },
      },
      update: {},
      create: {
        userId,
        storyId,
        conversationId,
        eventKey: `transfer_${itemId}_${targetCharacter.toLowerCase()}`,
        title: `Gave ${inventory[idx].name} to ${targetCharacter}`,
        description: `${inventory[idx].name} transferred to ${targetCharacter}`,
        sceneKey: state.currentSceneKey,
        metadata: { type: 'OBJECT_GIVEN', itemId, owner: targetCharacter },
      },
    });

    return inventory;
  }

  async recordPromise(
    userId: string,
    storyId: string,
    conversationId: string,
    promiseKey: string,
    promisor: string,
    promisee: string,
    description: string,
    status: PromiseStatus = 'ACTIVE',
  ) {
    return this.prisma.storyEvent.upsert({
      where: {
        userId_storyId_conversationId_eventKey: {
          userId,
          storyId,
          conversationId,
          eventKey: `promise_${promiseKey}`,
        },
      },
      update: {
        metadata: { type: 'PROMISE', promisor, promisee, status },
      },
      create: {
        userId,
        storyId,
        conversationId,
        eventKey: `promise_${promiseKey}`,
        title: `${promisor} promised ${promisee}`,
        description,
        metadata: { type: 'PROMISE', promisor, promisee, status },
      },
    });
  }

  async recordConflict(
    userId: string,
    storyId: string,
    conversationId: string,
    conflictKey: string,
    title: string,
    characters: string[],
    status: ConflictStatus = 'ACTIVE',
  ) {
    return this.prisma.storyEvent.upsert({
      where: {
        userId_storyId_conversationId_eventKey: {
          userId,
          storyId,
          conversationId,
          eventKey: `conflict_${conflictKey}`,
        },
      },
      update: {
        metadata: { type: 'CONFLICT', characters, status },
      },
      create: {
        userId,
        storyId,
        conversationId,
        eventKey: `conflict_${conflictKey}`,
        title,
        description: title,
        metadata: { type: 'CONFLICT', characters, status },
      },
    });
  }

  validateProposal(params: {
    proposedItemId?: string;
    inventory: InventoryItemRecord[];
    proposedCharacter?: string;
    presentCharacters?: string[];
  }): { valid: boolean; reason?: string } {
    if (params.proposedItemId) {
      const item = params.inventory.find(
        (i) => i.id.toLowerCase() === params.proposedItemId!.toLowerCase(),
      );
      if (!item || item.consumed || (item.owner && item.owner !== 'user')) {
        return {
          valid: false,
          reason: `Item "${params.proposedItemId}" is unavailable or owned by ${item?.owner ?? 'nobody'}`,
        };
      }
    }
    if (params.proposedCharacter && params.presentCharacters?.length) {
      const present = params.presentCharacters.some(
        (c) => c.toLowerCase() === params.proposedCharacter!.toLowerCase(),
      );
      if (!present) {
        return {
          valid: false,
          reason: `Character "${params.proposedCharacter}" is not present in the scene`,
        };
      }
    }
    return { valid: true };
  }
}
