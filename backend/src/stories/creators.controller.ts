import { Controller, Get, NotFoundException, Param, Query } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Controller('creators')
export class CreatorsController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  list(
    @Query('q') q?: string,
    @Query('limit') limit?: string,
  ) {
    const take = Math.min(Math.max(Number(limit) || 20, 1), 50);
    return this.prisma.creator.findMany({
      where: q
        ? {
            OR: [
              { name: { contains: q, mode: 'insensitive' } },
              { handle: { contains: q, mode: 'insensitive' } },
            ],
          }
        : undefined,
      select: {
        id: true,
        name: true,
        handle: true,
        avatarUrl: true,
        isVerified: true,
      },
      take,
    });
  }

  @Get(':id')
  async getById(@Param('id') id: string) {
    const creator = await this.prisma.creator.findUnique({
      where: { id },
      select: {
        id: true,
        name: true,
        handle: true,
        avatarUrl: true,
        isVerified: true,
      },
    });
    if (!creator) {
      throw new NotFoundException('Creator not found');
    }
    return creator;
  }
}
