import { Body, Controller, Get, Param, Post, Req, UseGuards } from '@nestjs/common';
import { IsString, MinLength } from 'class-validator';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { StoryEngineService } from './story-engine.service';

class SelectBranchDto {
  @IsString()
  @MinLength(1)
  branchId!: string;
}

@Controller('story-engine')
@UseGuards(JwtAuthGuard)
export class StoryEngineController {
  constructor(private readonly storyEngine: StoryEngineService) {}

  @Get(':storyId')
  async getProgress(
    @Req() req: { user: { userId: string } },
    @Param('storyId') storyId: string,
  ) {
    return this.storyEngine.getStoryProgress(req.user.userId, storyId);
  }

  @Post(':storyId/branch')
  async selectBranch(
    @Req() req: { user: { userId: string } },
    @Param('storyId') storyId: string,
    @Body() dto: SelectBranchDto,
  ) {
    return this.storyEngine.selectBranch(req.user.userId, storyId, dto.branchId);
  }
}
