import { BadRequestException, Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class WalletService {
  constructor(private readonly prisma: PrismaService) {}

  async getBalance(userId: string): Promise<number> {
    const wallet = await this.prisma.wallet.findUnique({ where: { userId } });
    return wallet?.coinBalance ?? 0;
  }

  /**
   * Server-authoritative atomic coin debit with idempotency protection.
   */
  async debitCoins(
    userId: string,
    amount: number,
    idempotencyKey: string,
    description: string,
  ): Promise<number> {
    if (amount <= 0) {
      throw new BadRequestException('Debit amount must be positive');
    }

    const scopedKey = `${userId}:${idempotencyKey}`;
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.transaction.findUnique({
        where: { idempotencyKey: scopedKey },
      });
      if (existing) {
        const wallet = await tx.wallet.findUniqueOrThrow({ where: { userId } });
        return wallet.coinBalance;
      }

      const wallet = await tx.wallet.findUniqueOrThrow({ where: { userId } });
      const debitResult = await tx.wallet.updateMany({
        where: { id: wallet.id, coinBalance: { gte: amount } },
        data: { coinBalance: { decrement: amount } },
      });
      if (debitResult.count === 0) {
        throw new BadRequestException('Insufficient coin balance');
      }

      const updated = await tx.wallet.findUniqueOrThrow({
        where: { id: wallet.id },
      });

      await tx.transaction.create({
        data: {
          walletId: wallet.id,
          idempotencyKey: scopedKey,
          type: 'DEBIT_AI_CHAT',
          coinsDelta: -amount,
          description,
        },
      });

      return updated.coinBalance;
    });
  }

  /**
   * Atomic refund when AI generation fails after a coin debit.
   */
  async refundCoins(
    userId: string,
    amount: number,
    idempotencyKey: string,
    description: string,
  ): Promise<number> {
    if (amount <= 0) {
      throw new BadRequestException('Refund amount must be positive');
    }
    const scopedKey = `${userId}:${idempotencyKey}`;
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.transaction.findUnique({
        where: { idempotencyKey: scopedKey },
      });
      if (existing) {
        const wallet = await tx.wallet.findUniqueOrThrow({ where: { userId } });
        return wallet.coinBalance;
      }

      const wallet = await tx.wallet.findUniqueOrThrow({ where: { userId } });
      const updated = await tx.wallet.update({
        where: { id: wallet.id },
        data: { coinBalance: { increment: amount } },
      });

      await tx.transaction.create({
        data: {
          walletId: wallet.id,
          idempotencyKey: scopedKey,
          type: 'REFUND_AI_FAILURE',
          coinsDelta: amount,
          description,
        },
      });

      return updated.coinBalance;
    });
  }
}
