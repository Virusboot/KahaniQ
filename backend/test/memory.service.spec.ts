import { NotFoundException } from '@nestjs/common';
import { MemoryService } from '../src/memory/memory.service';

describe('MemoryService', () => {
  it('prevents duplicate memory facts for the same user and story', async () => {
    const createMock = jest.fn();
    const prismaMock = {
      memoryFact: {
        findFirst: jest.fn().mockResolvedValue({ id: 'm1', fact: "User's name is Harsh" }),
        create: createMock,
        updateMany: jest.fn().mockResolvedValue({ count: 0 }),
      },
    } as any;

    const service = new MemoryService(prismaMock);
    await service.extractAndStoreFacts('u1', 's1', 'c1', 'My name is Harsh');
    expect(createMock).not.toHaveBeenCalled();
  });

  it('enforces user isolation on update and delete', async () => {
    const prismaMock = {
      memoryFact: {
        findFirst: jest.fn().mockResolvedValue(null),
      },
    } as any;

    const service = new MemoryService(prismaMock);
    await expect(service.updateFact('u2', 'm1', 'hacked')).rejects.toThrow(
      NotFoundException,
    );
    await expect(service.deleteFact('u2', 'm1')).rejects.toThrow(
      NotFoundException,
    );
  });
});
