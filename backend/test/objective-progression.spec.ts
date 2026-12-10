import { BadRequestException } from '@nestjs/common';
import { ObjectiveProgressionService } from '../src/story-engine/objective-progression.service';

describe('ObjectiveProgressionService', () => {
  const mockPrisma = {} as any;
  const service = new ObjectiveProgressionService(mockPrisma);

  it('rejects circular objective dependencies', () => {
    expect(() =>
      service.validateNoCircularDependencies([
        { key: 'obj_a', dependsOnKeys: ['obj_b'] },
        { key: 'obj_b', dependsOnKeys: ['obj_a'] },
      ]),
    ).toThrow(BadRequestException);
  });

  it('allows valid DAG dependencies', () => {
    expect(() =>
      service.validateNoCircularDependencies([
        { key: 'find_key', dependsOnKeys: [] },
        { key: 'unlock_door', dependsOnKeys: ['find_key'] },
        { key: 'find_evidence', dependsOnKeys: ['unlock_door'] },
      ]),
    ).not.toThrow();
  });

  it('satisfies completion rules only when all requirements are met', () => {
    const statusMap = new Map<string, string>([['find_key', 'COMPLETED']]);
    const snapshot = {
      location: 'library',
      clues: [{ title: 'Hidden Note' }],
      inventory: [{ id: 'silver_key', name: 'Silver Key', consumed: true }],
      eventKeys: ['door_unlocked'],
    };

    expect(
      service.areRulesSatisfied(
        {
          requiredLocation: 'library',
          requiredClueTitles: ['hidden note'],
          requiredConsumedItemIds: ['silver_key'],
          requiredEventKeys: ['door_unlocked'],
          requiredObjectiveKeys: ['find_key'],
        },
        snapshot,
        statusMap,
      ),
    ).toBe(true);

    expect(
      service.areRulesSatisfied(
        { requiredItemIds: ['golden_key'] },
        snapshot,
        statusMap,
      ),
    ).toBe(false);
  });
});
