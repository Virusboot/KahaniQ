import { BadRequestException, ServiceUnavailableException } from '@nestjs/common';
import { WalletService } from '../src/wallet/wallet.service';
import { ChatService } from '../src/chat/chat.service';

describe('Phase 9: Production Hardening & Reliability', () => {
  describe('WalletService concurrency & idempotency', () => {
    it('prevents negative balance when atomic updateMany matches 0 rows', async () => {
      const tx = {
        transaction: {
          findUnique: jest.fn().mockResolvedValue(null),
          create: jest.fn(),
        },
        wallet: {
          findUniqueOrThrow: jest.fn().mockResolvedValue({ id: 'w1', coinBalance: 1 }),
          updateMany: jest.fn().mockResolvedValue({ count: 0 }),
        },
      };
      const prisma = {
        $transaction: jest.fn((fn: (t: typeof tx) => Promise<number>) => fn(tx)),
      } as any;

      const walletService = new WalletService(prisma);

      await expect(
        walletService.debitCoins('u1', 1, 'k-concurrent', 'chat turn'),
      ).rejects.toThrow(BadRequestException);
      expect(tx.transaction.create).not.toHaveBeenCalled();
    });

    it('returns existing balance without double-debiting on duplicate idempotencyKey', async () => {
      const tx = {
        transaction: {
          findUnique: jest.fn().mockResolvedValue({ id: 'tx1', coinsDelta: -1 }),
          create: jest.fn(),
        },
        wallet: {
          findUniqueOrThrow: jest.fn().mockResolvedValue({ id: 'w1', coinBalance: 9 }),
          updateMany: jest.fn(),
        },
      };
      const prisma = {
        $transaction: jest.fn((fn: (t: typeof tx) => Promise<number>) => fn(tx)),
      } as any;

      const walletService = new WalletService(prisma);
      const balance = await walletService.debitCoins('u1', 1, 'k-dup', 'chat turn');

      expect(balance).toBe(9);
      expect(tx.wallet.updateMany).not.toHaveBeenCalled();
      expect(tx.transaction.create).not.toHaveBeenCalled();
    });

    it('refunds coins idempotently on AI failure', async () => {
      const tx = {
        transaction: {
          findUnique: jest.fn().mockResolvedValue(null),
          create: jest.fn().mockResolvedValue({ id: 'tx-ref' }),
        },
        wallet: {
          findUniqueOrThrow: jest.fn().mockResolvedValue({ id: 'w1', coinBalance: 8 }),
          update: jest.fn().mockResolvedValue({ id: 'w1', coinBalance: 9 }),
        },
      };
      const prisma = {
        $transaction: jest.fn((fn: (t: typeof tx) => Promise<number>) => fn(tx)),
      } as any;

      const walletService = new WalletService(prisma);
      const balance = await walletService.refundCoins('u1', 1, 'refund:k1', 'AI failure refund');

      expect(balance).toBe(9);
      expect(tx.transaction.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            type: 'REFUND_AI_FAILURE',
            coinsDelta: 1,
          }),
        }),
      );
    });
  });

  describe('ChatService failure refund & cross-user isolation', () => {
    it('refunds debited coin when AI router throws', async () => {
      const prisma = {
        story: {
          findUniqueOrThrow: jest.fn().mockResolvedValue({
            id: 's1',
            title: 'Test Story',
            language: 'Hindi',
            systemPrompt: 'Prompt',
            characters: [{ id: 'char1', name: 'Isha' }],
          }),
        },
        conversation: {
          upsert: jest.fn().mockResolvedValue({ id: 'c1', userId: 'u1', storyId: 's1' }),
        },
        message: {
          findMany: jest.fn().mockResolvedValue([]),
          create: jest.fn().mockResolvedValue({ id: 'm1' }),
        },
        relationshipState: {
          upsert: jest.fn().mockResolvedValue({
            trustScore: 0,
            affectionScore: 0,
            relationshipStage: 'STRANGER',
          }),
        },
        memoryFact: {
          findMany: jest.fn().mockResolvedValue([]),
        },
        memorySummary: {
          findFirst: jest.fn().mockResolvedValue(null),
        },
      } as any;

      const wallet = {
        debitCoins: jest.fn().mockResolvedValue(9),
        refundCoins: jest.fn().mockResolvedValue(10),
      } as any;

      const aiRouter = {
        generateTurn: jest.fn().mockRejectedValue(new ServiceUnavailableException('AI down')),
      } as any;

      const memory = {
        getMemoryContext: jest.fn().mockResolvedValue({ facts: [], summaries: [] }),
        processTurnMemory: jest.fn(),
      } as any;

      const storyState = {
        getState: jest.fn().mockResolvedValue(null),
        formatStateForPrompt: jest.fn().mockReturnValue(''),
      } as any;

      const storyEngine = {
        getEngineContext: jest.fn().mockResolvedValue(null),
      } as any;

      const emotionEngine = {
        getEmotionContext: jest.fn().mockResolvedValue(null),
        evaluateAndPersist: jest.fn().mockResolvedValue({
          primaryEmotion: 'NEUTRAL',
          intensity: 0.2,
        }),
      } as any;

      const chatService = new ChatService(
        prisma,
        wallet,
        aiRouter,
        memory,
        storyState,
        storyEngine,
        emotionEngine,
      );

      await expect(
        chatService.sendMessage({
          userId: 'u1',
          storyId: 's1',
          messageText: 'Hello',
          idempotencyKey: 'idem-fail-1',
          coinCost: 1,
        }),
      ).rejects.toThrow(ServiceUnavailableException);

      expect(wallet.debitCoins).toHaveBeenCalledWith(
        'u1',
        1,
        'debit:idem-fail-1',
        expect.any(String),
      );
      expect(wallet.refundCoins).toHaveBeenCalledWith(
        'u1',
        1,
        'refund:idem-fail-1',
        expect.any(String),
      );
    });

    it('scopes conversation upsert strictly by userId and storyId', async () => {
      const upsert = jest.fn().mockResolvedValue({ id: 'c-userB', userId: 'userB', storyId: 's1' });
      const prisma = {
        story: {
          findUniqueOrThrow: jest.fn().mockResolvedValue({
            id: 's1',
            title: 'Test Story',
            language: 'Hindi',
            systemPrompt: 'Prompt',
            characters: [{ id: 'char1', name: 'Isha' }],
          }),
        },
        conversation: { upsert },
        message: { findMany: jest.fn().mockResolvedValue([]) },
        relationshipState: {
          upsert: jest.fn().mockResolvedValue({
            trustScore: 0,
            affectionScore: 0,
            relationshipStage: 'STRANGER',
          }),
        },
        memoryFact: { findMany: jest.fn().mockResolvedValue([]) },
        memorySummary: { findFirst: jest.fn().mockResolvedValue(null) },
      } as any;

      const wallet = {
        debitCoins: jest.fn().mockResolvedValue(9),
        refundCoins: jest.fn().mockResolvedValue(10),
      } as any;
      const aiRouter = {
        generateTurn: jest.fn().mockRejectedValue(new ServiceUnavailableException('stop')),
      } as any;

      const chatService = new ChatService(
        prisma,
        wallet,
        aiRouter,
        { getMemoryContext: jest.fn().mockResolvedValue({ facts: [], summaries: [] }) } as any,
        { getState: jest.fn().mockResolvedValue(null), formatStateForPrompt: jest.fn().mockReturnValue('') } as any,
        { getEngineContext: jest.fn().mockResolvedValue(null) } as any,
        {
          getEmotionContext: jest.fn().mockResolvedValue(null),
          evaluateAndPersist: jest.fn().mockResolvedValue({
            primaryEmotion: 'NEUTRAL',
            intensity: 0.2,
          }),
        } as any,
      );

      await expect(
        chatService.sendMessage({
          userId: 'userB',
          storyId: 's1',
          messageText: 'Hi',
          idempotencyKey: 'idem-b',
          coinCost: 1,
        }),
      ).rejects.toThrow();
      expect(upsert).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { userId_storyId: { userId: 'userB', storyId: 's1' } },
        }),
      );
    });
  });
});
