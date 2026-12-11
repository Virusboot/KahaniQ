import {
  BadRequestException,
  Body,
  Controller,
  ForbiddenException,
  Get,
  NotFoundException,
  Param,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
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

  @UseGuards(JwtAuthGuard)
  @Post()
  async createCharacter(
    @Req() req: { user: { userId: string } },
    @Body()
    body: {
      storyId: string;
      name: string;
      roleTag?: string;
      portraitUrl?: string;
      introduction?: string;
      personality?: string;
      background?: string;
      scenario?: string;
    },
  ) {
    if (!body?.storyId?.trim() || !body?.name?.trim()) {
      throw new BadRequestException('storyId and name are required');
    }
    const story = await this.prisma.story.findUnique({
      where: { id: body.storyId.trim() },
      include: { creator: true },
    });
    if (!story) {
      throw new NotFoundException('Story not found');
    }
    if (story.creator.userId !== req.user.userId) {
      throw new ForbiddenException('You do not own this story');
    }
    return this.prisma.character.create({
      data: {
        storyId: story.id,
        creatorId: story.creatorId,
        name: body.name.trim(),
        roleTag: body.roleTag?.trim() || 'Supporting',
        portraitUrl: body.portraitUrl?.trim() || '',
        introduction: body.introduction?.trim() || '',
        personality: body.personality?.trim() || '',
        background: body.background?.trim() || '',
        scenario: body.scenario?.trim() || '',
        speakingStyle: 'Natural',
        systemPrompt: 'Stay in character.',
      },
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
  }

  @UseGuards(JwtAuthGuard)
  @Patch(':id')
  async updateCharacter(
    @Req() req: { user: { userId: string } },
    @Param('id') id: string,
    @Body()
    body: {
      name?: string;
      roleTag?: string;
      portraitUrl?: string;
      introduction?: string;
      personality?: string;
      background?: string;
      scenario?: string;
    },
  ) {
    const character = await this.prisma.character.findUnique({
      where: { id },
      include: { story: { include: { creator: true } } },
    });
    if (!character) {
      throw new NotFoundException('Character not found');
    }
    if (!character.story || character.story.creator.userId !== req.user.userId) {
      throw new ForbiddenException('You do not own this character');
    }
    return this.prisma.character.update({
      where: { id },
      data: {
        ...(body.name !== undefined ? { name: body.name.trim() } : {}),
        ...(body.roleTag !== undefined ? { roleTag: body.roleTag.trim() } : {}),
        ...(body.portraitUrl !== undefined ? { portraitUrl: body.portraitUrl.trim() } : {}),
        ...(body.introduction !== undefined ? { introduction: body.introduction.trim() } : {}),
        ...(body.personality !== undefined ? { personality: body.personality.trim() } : {}),
        ...(body.background !== undefined ? { background: body.background.trim() } : {}),
        ...(body.scenario !== undefined ? { scenario: body.scenario.trim() } : {}),
      },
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
  }
}
