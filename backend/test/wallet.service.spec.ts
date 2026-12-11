import { BadRequestException } from '@nestjs/common';
import { WalletService } from '../src/wallet/wallet.service';

describe('WalletService', () => {
  it('rejects non-positive debit amounts', async () => {
    const prismaMock = {} as any;
    const service = new WalletService(prismaMock);
    await expect(
      service.debitCoins('u1', 0, 'key-1', 'test'),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects debit when coin balance is insufficient', async () => {
    const prismaMock = {
      $transaction: async (fn: any) =>
        fn({
          transaction: { findUnique: async () => null },
          wallet: {
            findUniqueOrThrow: async () => ({ id: 'w1', coinBalance: 0 }),
            updateMany: async () => ({ count: 0 }),
          },
        }),
    } as any;
    const service = new WalletService(prismaMock);
    await expect(
      service.debitCoins('u1', 5, 'key-2', 'test'),
    ).rejects.toThrow(BadRequestException);
  });
});
