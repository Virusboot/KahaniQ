import { BadRequestException, Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export interface CompletionRules {
  requiredClueTitles?: string[];
  requiredItemIds?: string[];
  requiredConsumedItemIds?: string[];
  requiredLocation?: string;
  requiredEventKeys?: string[];
  requiredObjectiveKeys?: string[];
}

export interface AuthoritativeStateSnapshot {
  location: string | null;
  clues: Array<{ id?: string; title: string; status?: string }>;
  inventory: Array<{ id: string; name: string; consumed?: boolean }>;
  eventKeys: string[];
}

export interface ObjectiveView {
  key: string;
  title: string;
  description: string;
  type: string;
  status: string;
  progress: number;
  maxProgress: number;
  dependsOnKeys: string[];
  completedAt: Date | null;
}

@Injectable()
export class ObjectiveProgressionService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Detects circular dependencies among ObjectiveDefinition.dependsOnKeys.
   */
  validateNoCircularDependencies(
    defs: Array<{ key: string; dependsOnKeys: string[] }>,
  ): void {
    const graph = new Map<string, string[]>();
    for (const d of defs) {
      graph.set(d.key, d.dependsOnKeys ?? []);
    }

    const visiting = new Set<string>();
    const visited = new Set<string>();

    const dfs = (key: string) => {
      if (visiting.has(key)) {
        throw new BadRequestException(
          `Circular objective dependency detected involving "${key}"`,
        );
      }
      if (visited.has(key)) return;
      visiting.add(key);
      for (const dep of graph.get(key) ?? []) {
        dfs(dep);
      }
      visiting.delete(key);
      visited.add(key);
    };

    for (const d of defs) {
      dfs(d.key);
    }
  }

  async initializeObjectives(
    userId: string,
    storyId: string,
    conversationId: string,
  ): Promise<void> {
    const defs = await this.prisma.objectiveDefinition.findMany({
      where: { storyId },
      orderBy: { orderIndex: 'asc' },
    });
    if (defs.length === 0) return;

    this.validateNoCircularDependencies(defs);

    for (const def of defs) {
      const initialStatus =
        def.dependsOnKeys.length === 0 ? 'ACTIVE' : 'LOCKED';
      await this.prisma.objectiveProgress.upsert({
        where: {
          userId_storyId_conversationId_objectiveId: {
            userId,
            storyId,
            conversationId,
            objectiveId: def.id,
          },
        },
        update: {},
        create: {
          userId,
          storyId,
          conversationId,
          objectiveId: def.id,
          status: initialStatus,
          progress: 0,
          maxProgress: 1,
        },
      });
    }
  }

  async evaluateObjectives(
    userId: string,
    storyId: string,
    conversationId: string,
    snapshot: AuthoritativeStateSnapshot,
  ): Promise<{ newlyCompletedKeys: string[]; objectives: ObjectiveView[] }> {
    await this.initializeObjectives(userId, storyId, conversationId);

    const records = await this.prisma.objectiveProgress.findMany({
      where: { userId, storyId, conversationId },
      include: { objective: true },
      orderBy: { objective: { orderIndex: 'asc' } },
    });

    const statusByKey = new Map<string, string>();
    for (const r of records) {
      statusByKey.set(r.objective.key, r.status);
    }

    const newlyCompletedKeys: string[] = [];

    for (const rec of records) {
      // Completed or failed objectives never regress.
      if (rec.status === 'COMPLETED' || rec.status === 'FAILED') {
        continue;
      }

      // Unlock if all dependencies are COMPLETED.
      let currentStatus = rec.status;
      if (currentStatus === 'LOCKED') {
        const depsSatisfied = rec.objective.dependsOnKeys.every(
          (depKey) => statusByKey.get(depKey) === 'COMPLETED',
        );
        if (depsSatisfied) {
          currentStatus = 'ACTIVE';
          await this.prisma.objectiveProgress.update({
            where: { id: rec.id },
            data: { status: 'ACTIVE' },
          });
          statusByKey.set(rec.objective.key, 'ACTIVE');
        } else {
          continue;
        }
      }

      const rules = (rec.objective.completionRules ?? {}) as CompletionRules;
      if (this.areRulesSatisfied(rules, snapshot, statusByKey)) {
        await this.prisma.objectiveProgress.update({
          where: { id: rec.id },
          data: {
            status: 'COMPLETED',
            progress: rec.maxProgress,
            completedAt: new Date(),
          },
        });
        statusByKey.set(rec.objective.key, 'COMPLETED');
        newlyCompletedKeys.push(rec.objective.key);
      }
    }

    // Re-evaluate once more in case completing an objective unlocked a dependent one
    // whose requirements are already satisfied.
    if (newlyCompletedKeys.length > 0) {
      const updated = await this.prisma.objectiveProgress.findMany({
        where: { userId, storyId, conversationId },
        include: { objective: true },
        orderBy: { objective: { orderIndex: 'asc' } },
      });
      for (const rec of updated) {
        if (rec.status === 'LOCKED') {
          const depsSatisfied = rec.objective.dependsOnKeys.every(
            (depKey) => statusByKey.get(depKey) === 'COMPLETED',
          );
          if (depsSatisfied) {
            await this.prisma.objectiveProgress.update({
              where: { id: rec.id },
              data: { status: 'ACTIVE' },
            });
          }
        }
      }
    }

    const objectives = await this.getObjectives(
      userId,
      storyId,
      conversationId,
    );
    return { newlyCompletedKeys, objectives };
  }

  areRulesSatisfied(
    rules: CompletionRules,
    snapshot: AuthoritativeStateSnapshot,
    statusByKey: Map<string, string>,
  ): boolean {
    const hasAnyRule =
      (rules.requiredClueTitles?.length ?? 0) > 0 ||
      (rules.requiredItemIds?.length ?? 0) > 0 ||
      (rules.requiredConsumedItemIds?.length ?? 0) > 0 ||
      Boolean(rules.requiredLocation) ||
      (rules.requiredEventKeys?.length ?? 0) > 0 ||
      (rules.requiredObjectiveKeys?.length ?? 0) > 0;

    if (!hasAnyRule) return false;

    if (rules.requiredLocation) {
      if (
        (snapshot.location ?? '').trim().toLowerCase() !==
        rules.requiredLocation.trim().toLowerCase()
      ) {
        return false;
      }
    }

    if (rules.requiredClueTitles?.length) {
      const clueTitles = new Set(
        snapshot.clues.map((c) => c.title.trim().toLowerCase()),
      );
      for (const reqTitle of rules.requiredClueTitles) {
        if (!clueTitles.has(reqTitle.trim().toLowerCase())) {
          return false;
        }
      }
    }

    if (rules.requiredItemIds?.length) {
      for (const reqId of rules.requiredItemIds) {
        const needle = reqId.trim().toLowerCase();
        const matched = snapshot.inventory.some((i) => {
          const id = i.id.trim().toLowerCase();
          const normName = i.name.trim().toLowerCase().replace(/\s+/g, '_');
          return id === needle || id.startsWith(`${needle}_`) || normName === needle || normName.startsWith(`${needle}_`);
        });
        if (!matched) {
          return false;
        }
      }
    }

    if (rules.requiredConsumedItemIds?.length) {
      for (const reqId of rules.requiredConsumedItemIds) {
        const needle = reqId.trim().toLowerCase();
        const matched = snapshot.inventory.some((i) => {
          if (i.consumed !== true) return false;
          const id = i.id.trim().toLowerCase();
          const normName = i.name.trim().toLowerCase().replace(/\s+/g, '_');
          return id === needle || id.startsWith(`${needle}_`) || normName === needle || normName.startsWith(`${needle}_`);
        });
        if (!matched) {
          return false;
        }
      }
    }

    if (rules.requiredEventKeys?.length) {
      const events = new Set(snapshot.eventKeys);
      for (const reqEvent of rules.requiredEventKeys) {
        if (!events.has(reqEvent)) {
          return false;
        }
      }
    }

    if (rules.requiredObjectiveKeys?.length) {
      for (const reqObj of rules.requiredObjectiveKeys) {
        if (statusByKey.get(reqObj) !== 'COMPLETED') {
          return false;
        }
      }
    }

    return true;
  }

  async getObjectives(
    userId: string,
    storyId: string,
    conversationId: string,
  ): Promise<ObjectiveView[]> {
    const records = await this.prisma.objectiveProgress.findMany({
      where: { userId, storyId, conversationId },
      include: { objective: true },
      orderBy: { objective: { orderIndex: 'asc' } },
    });

    return records.map((r) => ({
      key: r.objective.key,
      title: r.objective.title,
      description: r.objective.description,
      type: r.objective.type,
      status: r.status,
      progress: r.progress,
      maxProgress: r.maxProgress,
      dependsOnKeys: r.objective.dependsOnKeys,
      completedAt: r.completedAt,
    }));
  }
}
