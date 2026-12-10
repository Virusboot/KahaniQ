import { StoryStateService } from '../src/story-state/story-state.service';

describe('StoryStateService', () => {
  it('returns empty state when no conversation exists', async () => {
    const prismaMock = {
      conversation: { findUnique: jest.fn().mockResolvedValue(null) },
    } as any;
    const service = new StoryStateService(prismaMock);
    const state = await service.getState('u1', 's1');
    expect(state).toEqual({
      location: null,
      clues: [],
      inventory: [],
      objectives: [],
      events: [],
    });
  });

  it('prevents duplicate clues and inventory items and blocks regression of completed objectives', async () => {
    const upsertMock = jest.fn();
    const prismaMock = {
      storyState: {
        findUnique: jest.fn().mockResolvedValue({
          location: 'Library',
          clues: [{ id: 'c1', title: 'Locked door', status: 'discovered' }],
          inventory: [{ id: 'i1', name: 'Silver Key', consumed: true }],
          objectives: [{ id: 'o1', title: 'Find key', status: 'completed' }],
          events: [],
        }),
        upsert: upsertMock,
      },
    } as any;

    const service = new StoryStateService(prismaMock);
    await service.applyValidatedUpdates('u1', 's1', 'conv1', {
      newClues: [{ id: 'c1', title: 'Locked door' }],
      acquiredItems: [{ id: 'i1', name: 'Silver Key' }],
      newObjectives: [{ id: 'o1', title: 'Find key' }],
    });

    const updateArg = upsertMock.mock.calls[0][0].update;
    expect(updateArg.clues).toHaveLength(1);
    expect(updateArg.inventory).toHaveLength(1);
    expect(updateArg.inventory[0].consumed).toBe(true);
    expect(updateArg.objectives[0].status).toBe('completed');
  });

  it('supports acquiring multiple distinct items without merging them', async () => {
    const upsertMock = jest.fn();
    const prismaMock = {
      storyState: {
        findUnique: jest.fn().mockResolvedValue(null),
        upsert: upsertMock,
      },
    } as any;

    const service = new StoryStateService(prismaMock);
    await service.applyValidatedUpdates('u1', 's1', 'conv1', {
      acquiredItems: [
        { id: 'silver_key', name: 'silver key' },
        { id: 'flashlight', name: 'flashlight' },
      ],
    });

    const createArg = upsertMock.mock.calls[0][0].create;
    expect(createArg.inventory).toHaveLength(2);
  });

  it('deduplicates clues by normalized title regardless of casing', async () => {
    const upsertMock = jest.fn();
    const prismaMock = {
      storyState: {
        findUnique: jest.fn().mockResolvedValue({
          location: 'Library',
          clues: [{ id: 'c1', title: 'Hidden Note', status: 'discovered' }],
          inventory: [],
          objectives: [],
          events: [],
        }),
        upsert: upsertMock,
      },
    } as any;

    const service = new StoryStateService(prismaMock);
    await service.applyValidatedUpdates('u1', 's1', 'conv1', {
      newClues: [{ id: 'c2', title: ' hidden note ' }],
    });

    const updateArg = upsertMock.mock.calls[0][0].update;
    expect(updateArg.clues).toHaveLength(1);
  });
});
