import { Controller, Get, NotFoundException, Param, Query } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Controller('characters')
export class CharactersController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  list(
    @Query('q') q?: string,
    @Query('limit') limit?: string,
  ) {
    const take = Math.min(Math.max(Number(limit) || 20, 1), 50);
    return this.prisma.character.findMany({
      where: {
        story: { isPublished: true },
        ...(q
          ? {
              OR: [
                { name: { contains: q, mode: 'insensitive' } },
                { roleTag: { contains: q, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      select: {
        id: true,
        name: true,
        roleTag: true,
        portraitUrl: true,
        introduction: true,
        storyId: true,
      },
      orderBy: { createdAt: 'desc' },
      take,
    });
  }

  @Get(':id')
  async getById(@Param('id') id: string) {
    const character = await this.prisma.character.findFirst({
      where: { id, story: { isPublished: true } },
      select: {
        id: true,
        name: true,
        roleTag: true,
        portraitUrl: true,
        introduction: true,
        personality: true,
        background: true,
        scenario: true,
        storyId: true,
      },
    });
    if (!character) {
      throw new NotFoundException('Character not found');
    }
    return character;
  }
}
