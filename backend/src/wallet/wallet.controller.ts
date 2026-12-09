import { Controller, Get, Request, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../prisma/prisma.service';
import { WalletService } from './wallet.service';

@UseGuards(JwtAuthGuard)
@Controller('wallet')
export class WalletController {
  constructor(
    private readonly wallet: WalletService,
    private readonly prisma: PrismaService,
  ) {}

  @Get('balance')
  async getBalance(@Request() req: { user: { userId: string } }) {
    const coinBalance = await this.wallet.getBalance(req.user.userId);
    return { coinBalance };
  }

  @Get('transactions')
  async getTransactions(@Request() req: { user: { userId: string } }) {
    const wallet = await this.prisma.wallet.findUnique({
      where: { userId: req.user.userId },
    });
    if (!wallet) return [];
    return this.prisma.transaction.findMany({
      where: { walletId: wallet.id },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }
}
