import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { StoriesController } from '../src/stories/stories.controller';

describe('Phase 15: Story CRUD & Community APIs', () => {
  it('creates a story and auto-creates Creator profile if missing', async () => {
    const prisma = {
      creator: {
        findUnique: jest.fn().mockResolvedValue(null),
        create: jest.fn().mockResolvedValue({ id: 'cr1', userId: 'u1' }),
      },
      user: {
        findUniqueOrThrow: jest.fn().mockResolvedValue({ id: 'u1', email: 'harsh@kahaniq.local' }),
      },
      story: {
        create: jest.fn().mockResolvedValue({ id: 's1', title: 'My Story', creatorId: 'cr1' }),
      },
    } as any;

    const controller = new StoriesController(prisma);
    const created = await controller.createStory(
      { user: { userId: 'u1' } },
      { title: 'My Story', language: 'Hindi' },
    );

    expect(created.id).toBe('s1');
    expect(prisma.creator.create).toHaveBeenCalled();
  });

  it('rejects story update from non-owner with ForbiddenException', async () => {
    const prisma = {
      story: {
        findUnique: jest.fn().mockResolvedValue({
          id: 's1',
          creator: { userId: 'owner-1' },
        }),
      },
    } as any;

    const controller = new StoriesController(prisma);
    await expect(
      controller.updateStory({ user: { userId: 'other-user' } }, 's1', { title: 'Hacked' }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects comment deletion from non-owner with ForbiddenException', async () => {
    const prisma = {
      comment: {
        findUnique: jest.fn().mockResolvedValue({ id: 'c1', userId: 'owner-1' }),
      },
    } as any;

    const controller = new StoriesController(prisma);
    await expect(
      controller.deleteComment({ user: { userId: 'other-user' } }, 'c1'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('validates rating score range 1..5 and updates story ratingAvg', async () => {
    const prisma = {
      rating: {
        upsert: jest.fn().mockResolvedValue({ id: 'r1', score: 5 }),
        aggregate: jest.fn().mockResolvedValue({ _avg: { score: 4.5 }, _count: { score: 2 } }),
      },
      story: {
        update: jest.fn().mockResolvedValue({ id: 's1', ratingAvg: 4.5 }),
      },
    } as any;

    const controller = new StoriesController(prisma);

    await expect(
      controller.rateStory({ user: { userId: 'u1' } }, 's1', { score: 6 }),
    ).rejects.toThrow(BadRequestException);

    const res = await controller.rateStory({ user: { userId: 'u1' } }, 's1', { score: 5 });
    expect(res).toEqual({ average: 4.5, count: 2 });
    expect(prisma.story.update).toHaveBeenCalledWith({
      where: { id: 's1' },
      data: { ratingAvg: 4.5 },
    });
  });
});
