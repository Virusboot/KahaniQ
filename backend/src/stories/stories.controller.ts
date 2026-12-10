import { Controller, Get, NotFoundException, Param, Query } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Controller('stories')
export class StoriesController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  listPublished(
    @Query('q') q?: string,
    @Query('genre') genre?: string,
    @Query('language') language?: string,
    @Query('limit') limit?: string,
  ) {
    const take = Math.min(Math.max(Number(limit) || 20, 1), 50);
    return this.prisma.story.findMany({
      where: {
        isPublished: true,
        ...(q
          ? {
              OR: [
                { title: { contains: q, mode: 'insensitive' } },
                { shortDescription: { contains: q, mode: 'insensitive' } },
              ],
            }
          : {}),
        ...(genre ? { genres: { has: genre } } : {}),
        ...(language ? { language: { equals: language, mode: 'insensitive' } } : {}),
      },
      include: { creator: true },
      orderBy: { createdAt: 'desc' },
      take,
    });
  }

  @Get(':id')
  async getById(@Param('id') id: string) {
    const story = await this.prisma.story.findFirst({
      where: { id, isPublished: true },
      include: { creator: true, characters: true, media: true },
    });
    if (!story) {
      throw new NotFoundException('Story not found');
    }
    return story;
  }
}
