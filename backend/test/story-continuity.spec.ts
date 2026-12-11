import { BadRequestException } from '@nestjs/common';
import { StoryContinuityService } from '../src/story-engine/story-continuity.service';

describe('StoryContinuityService', () => {
  it('transfers object ownership to character and blocks reuse by user', async () => {
    let savedInventory: any[] = [
      { id: 'silver_key', name: 'Silver Key', consumed: false },
    ];
    const mockPrisma: any = {
      storyState: {
        findUnique: jest.fn().mockImplementation(async () => ({
          id: 'st1',
          currentSceneKey: 'scene_old_library',
          inventory: savedInventory,
        })),
        update: jest.fn().mockImplementation(async ({ data }) => {
          savedInventory = data.inventory;
        }),
      },
      storyEvent: {
        upsert: jest.fn().mockResolvedValue({}),
      },
    };

    const service = new StoryContinuityService(mockPrisma);
    const updated = await service.transferObjectToCharacter(
      'u1',
      's1',
      'c1',
      'silver_key',
      'Isha',
    );
    expect(updated[0].owner).toBe('Isha');

    const validation = service.validateProposal({
      proposedItemId: 'silver_key',
      inventory: updated,
    });
    expect(validation.valid).toBe(false);
    expect(validation.reason).toContain('Isha');
  });

  it('rejects unavailable item transfer and absent character proposals', async () => {
    const service = new StoryContinuityService({
      storyState: {
        findUnique: jest.fn().mockResolvedValue({
          id: 'st1',
          inventory: [{ id: 'silver_key', name: 'Silver Key', consumed: true }],
        }),
      },
    } as any);

    await expect(
      service.transferObjectToCharacter('u1', 's1', 'c1', 'silver_key', 'Isha'),
    ).rejects.toThrow(BadRequestException);

    const charCheck = service.validateProposal({
      inventory: [],
      proposedCharacter: 'Vivaan',
      presentCharacters: ['Isha'],
    });
    expect(charCheck.valid).toBe(false);
  });
});
