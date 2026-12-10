import { Controller, Get, Param, Request, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { StoryStateService } from './story-state.service';

@UseGuards(JwtAuthGuard)
@Controller('story-state')
export class StoryStateController {
  constructor(private readonly storyState: StoryStateService) {}

  @Get(':storyId')
  getState(
    @Param('storyId') storyId: string,
    @Request() req: { user: { userId: string } },
  ) {
    return this.storyState.getState(req.user.userId, storyId);
  }
}
