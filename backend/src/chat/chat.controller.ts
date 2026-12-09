import {
  Body,
  Controller,
  Get,
  Param,
  Post,
  Request,
  UseGuards,
} from '@nestjs/common';
import { IsString, MaxLength, MinLength } from 'class-validator';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../prisma/prisma.service';
import { ChatService } from './chat.service';

class SendChatDto {
  @IsString()
  @MinLength(1)
  @MaxLength(2000)
  message!: string;

  @IsString()
  @MinLength(8)
  idempotencyKey!: string;
}

@UseGuards(JwtAuthGuard)
@Controller()
export class ChatController {
  constructor(
    private readonly chat: ChatService,
    private readonly prisma: PrismaService,
  ) {}

  @Get('conversations')
  listConversations(@Request() req: { user: { userId: string } }) {
    return this.prisma.conversation.findMany({
      where: { userId: req.user.userId },
      include: { story: true, character: true },
      orderBy: { updatedAt: 'desc' },
    });
  }

  @Get('conversations/:storyId/messages')
  async getMessages(
    @Param('storyId') storyId: string,
    @Request() req: { user: { userId: string } },
  ) {
    const conversation = await this.prisma.conversation.findUnique({
      where: {
        userId_storyId: { userId: req.user.userId, storyId },
      },
    });
    if (!conversation) return [];
    return this.prisma.message.findMany({
      where: { conversationId: conversation.id },
      orderBy: { createdAt: 'asc' },
    });
  }

  @Post('chat/:storyId')
  sendMessage(
    @Param('storyId') storyId: string,
    @Body() dto: SendChatDto,
    @Request() req: { user: { userId: string } },
  ) {
    return this.chat.sendMessage({
      userId: req.user.userId,
      storyId,
      messageText: dto.message,
      idempotencyKey: dto.idempotencyKey,
      coinCost: 1,
    });
  }
}
