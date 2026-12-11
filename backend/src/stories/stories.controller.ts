import {
  BadRequestException,
  Body,
  Controller,
  Delete,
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

  @UseGuards(JwtAuthGuard)
  @Post()
  async createStory(
    @Req() req: { user: { userId: string } },
    @Body()
    body: {
      title: string;
      shortDescription?: string;
      premise?: string;
      language?: string;
      genres?: string[];
      posterUrl?: string;
      isPublished?: boolean;
    },
  ) {
    if (!body?.title?.trim()) {
      throw new BadRequestException('Story title is required');
    }
    let creator = await this.prisma.creator.findUnique({
      where: { userId: req.user.userId },
    });
    if (!creator) {
      const user = await this.prisma.user.findUniqueOrThrow({
        where: { id: req.user.userId },
      });
      const baseName = user.email.split('@')[0] || 'creator';
      creator = await this.prisma.creator.create({
        data: {
          userId: req.user.userId,
          name: baseName,
          handle: `@${baseName.toLowerCase().replace(/[^a-z0-9_]/g, '')}_${req.user.userId.slice(-4)}`,
        },
      });
    }
    return this.prisma.story.create({
      data: {
        creatorId: creator.id,
        title: body.title.trim(),
        shortDescription: body.shortDescription?.trim() || '',
        premise: body.premise?.trim() || '',
        language: body.language?.trim() || 'Hindi',
        genres: Array.isArray(body.genres) && body.genres.length > 0 ? body.genres : ['Drama'],
        posterUrl: body.posterUrl?.trim() || '',
        isPublished: body.isPublished ?? true,
      },
    });
  }

  @UseGuards(JwtAuthGuard)
  @Patch(':id')
  async updateStory(
    @Req() req: { user: { userId: string } },
    @Param('id') id: string,
    @Body()
    body: {
      title?: string;
      shortDescription?: string;
      premise?: string;
      language?: string;
      genres?: string[];
      posterUrl?: string;
      isPublished?: boolean;
    },
  ) {
    const story = await this.prisma.story.findUnique({
      where: { id },
      include: { creator: true },
    });
    if (!story) {
      throw new NotFoundException('Story not found');
    }
    if (story.creator.userId !== req.user.userId) {
      throw new ForbiddenException('You do not own this story');
    }
    return this.prisma.story.update({
      where: { id },
      data: {
        ...(body.title !== undefined ? { title: body.title.trim() } : {}),
        ...(body.shortDescription !== undefined
            ? { shortDescription: body.shortDescription.trim() }
            : {}),
        ...(body.premise !== undefined ? { premise: body.premise.trim() } : {}),
        ...(body.language !== undefined ? { language: body.language.trim() } : {}),
        ...(body.genres !== undefined ? { genres: body.genres } : {}),
        ...(body.posterUrl !== undefined ? { posterUrl: body.posterUrl.trim() } : {}),
        ...(body.isPublished !== undefined ? { isPublished: body.isPublished } : {}),
      },
    });
  }

  @Get(':id/comments')
  listComments(@Param('id') id: string) {
    return this.prisma.comment.findMany({
      where: { storyId: id },
      include: { user: { select: { id: true, email: true } } },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  @UseGuards(JwtAuthGuard)
  @Post(':id/comments')
  async createComment(
    @Req() req: { user: { userId: string } },
    @Param('id') id: string,
    @Body() body: { text: string },
  ) {
    const text = body?.text?.trim();
    if (!text) {
      throw new BadRequestException('Comment text is required');
    }
    return this.prisma.comment.create({
      data: { userId: req.user.userId, storyId: id, text },
    });
  }

  @UseGuards(JwtAuthGuard)
  @Delete(':id/comments/:commentId')
  async deleteComment(
    @Req() req: { user: { userId: string } },
    @Param('commentId') commentId: string,
  ) {
    const comment = await this.prisma.comment.findUnique({
      where: { id: commentId },
    });
    if (!comment) {
      throw new NotFoundException('Comment not found');
    }
    if (comment.userId !== req.user.userId) {
      throw new ForbiddenException('You do not own this comment');
    }
    await this.prisma.comment.delete({ where: { id: commentId } });
    return { deleted: true };
  }

  @UseGuards(JwtAuthGuard)
  @Post(':id/like')
  async likeStory(
    @Req() req: { user: { userId: string } },
    @Param('id') id: string,
  ) {
    await this.prisma.like.upsert({
      where: { userId_storyId: { userId: req.user.userId, storyId: id } },
      update: {},
      create: { userId: req.user.userId, storyId: id },
    });
    const count = await this.prisma.like.count({ where: { storyId: id } });
    return { liked: true, count };
  }

  @UseGuards(JwtAuthGuard)
  @Delete(':id/like')
  async unlikeStory(
    @Req() req: { user: { userId: string } },
    @Param('id') id: string,
  ) {
    await this.prisma.like.deleteMany({
      where: { userId: req.user.userId, storyId: id },
    });
    const count = await this.prisma.like.count({ where: { storyId: id } });
    return { liked: false, count };
  }

  @UseGuards(JwtAuthGuard)
  @Post(':id/ratings')
  async rateStory(
    @Req() req: { user: { userId: string } },
    @Param('id') id: string,
    @Body() body: { score: number },
  ) {
    const score = Number(body?.score);
    if (!Number.isInteger(score) || score < 1 || score > 5) {
      throw new BadRequestException('Rating score must be an integer between 1 and 5');
    }
    await this.prisma.rating.upsert({
      where: { userId_storyId: { userId: req.user.userId, storyId: id } },
      update: { score },
      create: { userId: req.user.userId, storyId: id, score },
    });
    const agg = await this.prisma.rating.aggregate({
      where: { storyId: id },
      _avg: { score: true },
      _count: { score: true },
    });
    const avg = Number((agg._avg.score ?? 0).toFixed(2));
    await this.prisma.story.update({
      where: { id },
      data: { ratingAvg: avg },
    });
    return { average: avg, count: agg._count.score };
  }
}
