import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { CharactersController } from '../src/stories/characters.controller';

describe('Phase 17: Character Creation & Ownership', () => {
  it('creates a character when user owns the story', async () => {
    const prisma = {
      story: {
        findUnique: jest.fn().mockResolvedValue({
          id: 's1',
          creator: { userId: 'u1' },
        }),
      },
      character: {
        create: jest.fn().mockResolvedValue({
          id: 'ch1',
          name: 'Meera',
          storyId: 's1',
        }),
      },
    } as any;

    const controller = new CharactersController(prisma);
    const created = await controller.createCharacter(
      { user: { userId: 'u1' } },
      { storyId: 's1', name: 'Meera', personality: 'Calm' },
    );

    expect(created.id).toBe('ch1');
    expect(prisma.character.create).toHaveBeenCalled();
  });

  it('rejects character creation on another user story with ForbiddenException', async () => {
    const prisma = {
      story: {
        findUnique: jest.fn().mockResolvedValue({
          id: 's1',
          creator: { userId: 'owner-1' },
        }),
      },
    } as any;

    const controller = new CharactersController(prisma);
    await expect(
      controller.createCharacter(
        { user: { userId: 'other-user' } },
        { storyId: 's1', name: 'Intruder' },
      ),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects character creation without name or storyId', async () => {
    const controller = new CharactersController({} as any);
    await expect(
      controller.createCharacter({ user: { userId: 'u1' } }, { storyId: '', name: '' }),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects character update from non-owner with ForbiddenException', async () => {
    const prisma = {
      character: {
        findUnique: jest.fn().mockResolvedValue({
          id: 'ch1',
          story: { creator: { userId: 'owner-1' } },
        }),
      },
    } as any;

    const controller = new CharactersController(prisma);
    await expect(
      controller.updateCharacter({ user: { userId: 'other-user' } }, 'ch1', { name: 'Hacked' }),
    ).rejects.toThrow(ForbiddenException);
  });
});
