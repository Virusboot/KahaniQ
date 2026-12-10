import { ObjectiveProgressionService } from '../src/story-engine/objective-progression.service';
import { StoryEngineService } from '../src/story-engine/story-engine.service';

describe('StoryEngineService', () => {
  it('transitions scene_old_library -> scene_restricted_corridor -> scene_secret_room -> ending_truth_revealed', async () => {
    let currentSceneKey = 'scene_old_library';
    let isCompleted = false;
    let endingKey: string | null = null;
    const events: Array<{ eventKey: string }> = [];

    const mockPrisma: any = {
      objectiveDefinition: { findMany: jest.fn().mockResolvedValue([]) },
      objectiveProgress: { findMany: jest.fn().mockResolvedValue([]) },
      storyState: {
        findUnique: jest.fn().mockImplementation(async () => ({
          id: 'st1',
          userId: 'u1',
          storyId: 's1',
          conversationId: 'c1',
          location: 'library',
          currentChapterKey: 'ch1_discovery',
          currentSceneKey,
          isCompleted,
          endingKey,
          clues: [],
          inventory: [{ id: 'silver_key_from_the_desk', name: 'silver key', consumed: true }],
        })),
        update: jest.fn().mockImplementation(async ({ data }) => {
          if (data.currentSceneKey) currentSceneKey = data.currentSceneKey;
          if (data.isCompleted !== undefined) isCompleted = data.isCompleted;
          if (data.endingKey !== undefined) endingKey = data.endingKey;
        }),
      },
      storyEvent: {
        findMany: jest.fn().mockImplementation(async () => events),
        upsert: jest.fn().mockImplementation(async ({ create }) => {
          if (!events.some((e) => e.eventKey === create.eventKey)) {
            events.push({ eventKey: create.eventKey });
          }
        }),
      },
      storyBranch: {
        findMany: jest.fn().mockImplementation(async ({ where }) => {
          if (where.fromSceneKey === 'scene_old_library') {
            return [
              {
                id: 'b1',
                fromSceneKey: 'scene_old_library',
                toSceneKey: 'scene_restricted_corridor',
                choiceLabel: 'Enter the Restricted Corridor',
                conditionJson: { requiredConsumedItemIds: ['silver_key'] },
                consequenceJson: { eventKey: 'entered_corridor', eventTitle: 'Entered' },
              },
            ];
          }
          if (where.fromSceneKey === 'scene_restricted_corridor') {
            return [
              {
                id: 'b2',
                fromSceneKey: 'scene_restricted_corridor',
                toSceneKey: 'scene_secret_room',
                choiceLabel: 'Open the secret room',
                conditionJson: { matchUserText: ['open the secret room'] },
                consequenceJson: { eventKey: 'opened_secret_room', eventTitle: 'Opened' },
              },
            ];
          }
          return [];
        }),
      },
      storyScene: {
        findUnique: jest.fn().mockImplementation(async ({ where }) => ({
          key: where.storyId_key.key,
          location: where.storyId_key.key === 'scene_restricted_corridor' ? 'corridor' : 'secret_room',
          chapter: { key: where.storyId_key.key === 'scene_secret_room' ? 'ch2_secret_room' : 'ch1_discovery' },
        })),
      },
      storyEnding: {
        findMany: jest.fn().mockResolvedValue([
          {
            key: 'ending_truth_revealed',
            conditionJson: {
              requiredSceneKey: 'scene_secret_room',
              requiredEventKeys: ['opened_secret_room'],
            },
          },
        ]),
      },
    };

    const objService = new ObjectiveProgressionService(mockPrisma);
    const engine = new StoryEngineService(mockPrisma, objService);

    const r1 = await engine.evaluateAndApplyProgression('u1', 's1', 'c1', 'I use the silver key', 1);
    expect(r1.transitionedToScene).toBe('scene_restricted_corridor');
    expect(currentSceneKey).toBe('scene_restricted_corridor');
    expect(isCompleted).toBe(false);

    const r2 = await engine.evaluateAndApplyProgression('u1', 's1', 'c1', 'I open the secret room.', 2);
    expect(r2.transitionedToScene).toBe('scene_secret_room');
    expect(r2.triggeredEndingKey).toBe('ending_truth_revealed');
    expect(isCompleted).toBe(true);

    // Completed story immutability: subsequent turns must not change scene or ending
    const r3 = await engine.evaluateAndApplyProgression('u1', 's1', 'c1', 'I leave the secret room unopened.', 3);
    expect(r3.transitionedToScene).toBeNull();
    expect(r3.triggeredEndingKey).toBe('ending_truth_revealed');
    expect(currentSceneKey).toBe('scene_secret_room');
  });

  it('blocks negated/hypothetical branch text and supports Branch B silent departure ending', async () => {
    let currentSceneKey = 'scene_restricted_corridor';
    let isCompleted = false;
    let endingKey: string | null = null;
    const events: Array<{ eventKey: string }> = [];

    const mockPrisma: any = {
      objectiveDefinition: { findMany: jest.fn().mockResolvedValue([]) },
      objectiveProgress: { findMany: jest.fn().mockResolvedValue([]) },
      storyState: {
        findUnique: jest.fn().mockImplementation(async () => ({
          id: 'st2',
          userId: 'u2',
          storyId: 's1',
          conversationId: 'c2',
          location: 'corridor',
          currentChapterKey: 'ch1_discovery',
          currentSceneKey,
          isCompleted,
          endingKey,
          clues: [],
          inventory: [{ id: 'silver_key', name: 'silver key', consumed: true }],
        })),
        update: jest.fn().mockImplementation(async ({ data }) => {
          if (data.currentSceneKey) currentSceneKey = data.currentSceneKey;
          if (data.isCompleted !== undefined) isCompleted = data.isCompleted;
          if (data.endingKey !== undefined) endingKey = data.endingKey;
        }),
      },
      storyEvent: {
        findMany: jest.fn().mockImplementation(async () => events),
        upsert: jest.fn().mockImplementation(async ({ create }) => {
          if (!events.some((e) => e.eventKey === create.eventKey)) {
            events.push({ eventKey: create.eventKey });
          }
        }),
      },
      storyBranch: {
        findMany: jest.fn().mockResolvedValue([
          {
            id: 'b3',
            fromSceneKey: 'scene_restricted_corridor',
            toSceneKey: 'scene_library_exit',
            choiceLabel: 'Leave the secret room unopened',
            conditionJson: { matchUserText: ['leave the secret room unopened'] },
            consequenceJson: { eventKey: 'left_secret_room', eventTitle: 'Left' },
          },
        ]),
      },
      storyScene: {
        findUnique: jest.fn().mockResolvedValue({
          key: 'scene_library_exit',
          location: 'courtyard',
          chapter: { key: 'ch2_secret_room' },
        }),
      },
      storyEnding: {
        findMany: jest.fn().mockResolvedValue([
          {
            key: 'ending_silent_departure',
            conditionJson: {
              requiredSceneKey: 'scene_library_exit',
              requiredEventKeys: ['left_secret_room'],
            },
          },
        ]),
      },
    };

    const objService = new ObjectiveProgressionService(mockPrisma);
    const engine = new StoryEngineService(mockPrisma, objService);

    // Negated/question must not trigger branch
    const rNeg = await engine.evaluateAndApplyProgression('u2', 's1', 'c2', 'Should I leave the secret room unopened?', 1);
    expect(rNeg.transitionedToScene).toBeNull();
    expect(isCompleted).toBe(false);

    // Valid Branch B action triggers ending_silent_departure
    const rValid = await engine.evaluateAndApplyProgression('u2', 's1', 'c2', 'I leave the secret room unopened.', 2);
    expect(rValid.transitionedToScene).toBe('scene_library_exit');
    expect(rValid.triggeredEndingKey).toBe('ending_silent_departure');
    expect(isCompleted).toBe(true);
  });
});
