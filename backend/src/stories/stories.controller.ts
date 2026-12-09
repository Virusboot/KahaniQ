import { Controller, Get, NotFoundException, Param } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Controller('stories')
export class StoriesController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  listPublished() {
    return this.prisma.story.findMany({
      where: { isPublished: true },
      include: { creator: true },
      orderBy: { createdAt: 'desc' },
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
