import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export type MultiCharEventType =
  | 'CHARACTER_HELPED'
  | 'CHARACTER_BETRAYED'
  | 'CHARACTER_ARGUMENT'
  | 'PROMISE_MADE'
  | 'PROMISE_BROKEN'
  | 'SECRET_DISCOVERED';

export interface CharacterRelationshipView {
  fromCharacterId: string;
  toCharacterId: string;
  trust: number;
  respect: number;
  rivalry: number;
  friendship: number;
  resentment: number;
  notes: string;
}

@Injectable()
export class MultiCharacterService {
  constructor(private readonly prisma: PrismaService) {}

  private clamp(v: number): number {
    return Math.max(0, Math.min(100, Math.round(v)));
  }

  async getOrCreateRelationship(
    storyId: string,
    fromCharacterId: string,
    toCharacterId: string,
  ): Promise<CharacterRelationshipView> {
    const existing = await this.prisma.characterRelationship.findUnique({
      where: {
        storyId_fromCharacterId_toCharacterId: {
          storyId,
          fromCharacterId,
          toCharacterId,
        },
      },
    });
    if (existing) {
      return existing;
    }
    return this.prisma.characterRelationship.create({
      data: {
        storyId,
        fromCharacterId,
        toCharacterId,
      },
    });
  }

  async applyRelationshipEvent(
    storyId: string,
    fromCharacterId: string,
    toCharacterId: string,
    eventType: MultiCharEventType,
    note = '',
  ): Promise<CharacterRelationshipView> {
    const current = await this.getOrCreateRelationship(
      storyId,
      fromCharacterId,
      toCharacterId,
    );

    let { trust, respect, rivalry, friendship, resentment } = current;
    if (eventType === 'CHARACTER_HELPED') {
      trust = this.clamp(trust + 12);
      friendship = this.clamp(friendship + 10);
      respect = this.clamp(respect + 8);
      resentment = this.clamp(resentment - 5);
    } else if (eventType === 'CHARACTER_BETRAYED' || eventType === 'PROMISE_BROKEN') {
      trust = this.clamp(trust - 25);
      resentment = this.clamp(resentment + 25);
      rivalry = this.clamp(rivalry + 15);
      friendship = this.clamp(friendship - 15);
    } else if (eventType === 'CHARACTER_ARGUMENT') {
      resentment = this.clamp(resentment + 10);
      rivalry = this.clamp(rivalry + 10);
      friendship = this.clamp(friendship - 8);
    } else if (eventType === 'PROMISE_MADE') {
      trust = this.clamp(trust + 5);
    } else if (eventType === 'SECRET_DISCOVERED') {
      trust = this.clamp(trust - 10);
    }

    return this.prisma.characterRelationship.update({
      where: {
        storyId_fromCharacterId_toCharacterId: {
          storyId,
          fromCharacterId,
          toCharacterId,
        },
      },
      data: {
        trust,
        respect,
        rivalry,
        friendship,
        resentment,
        notes: note || current.notes,
      },
    });
  }

  /**
   * Filters story characters to only those physically present in the current scene,
   * enforcing knowledge boundaries so absent characters cannot react to private events.
   */
  filterPresentCharacters<T extends { id: string; name: string }>(
    allCharacters: T[],
    charactersPresent?: string[],
  ): T[] {
    if (!charactersPresent || charactersPresent.length === 0) {
      return allCharacters;
    }
    const presentSet = new Set(
      charactersPresent.map((c) => c.trim().toLowerCase()),
    );
    return allCharacters.filter(
      (c) =>
        presentSet.has(c.name.trim().toLowerCase()) ||
        presentSet.has(c.id.trim().toLowerCase()),
    );
  }

  async getSceneRelationshipsSummary(
    storyId: string,
    presentCharacters: Array<{ id: string; name: string }>,
  ): Promise<string[]> {
    if (presentCharacters.length < 2) return [];
    const ids = presentCharacters.map((c) => c.id);
    const nameById = new Map(presentCharacters.map((c) => [c.id, c.name]));

    const rels = await this.prisma.characterRelationship.findMany({
      where: {
        storyId,
        fromCharacterId: { in: ids },
        toCharacterId: { in: ids },
      },
    });

    return rels.map(
      (r) =>
        `${nameById.get(r.fromCharacterId) ?? r.fromCharacterId} -> ${nameById.get(r.toCharacterId) ?? r.toCharacterId}: ` +
        `trust=${r.trust}, friendship=${r.friendship}, rivalry=${r.rivalry}, resentment=${r.resentment}`,
    );
  }
}
