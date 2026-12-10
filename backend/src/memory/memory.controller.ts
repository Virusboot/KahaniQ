import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Request,
  UseGuards,
} from '@nestjs/common';
import { IsString, MaxLength, MinLength } from 'class-validator';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { MemoryService } from './memory.service';

class UpdateMemoryDto {
  @IsString()
  @MinLength(2)
  @MaxLength(300)
  fact!: string;
}

@UseGuards(JwtAuthGuard)
@Controller('memories')
export class MemoryController {
  constructor(private readonly memory: MemoryService) {}

  @Get(':storyId')
  list(
    @Param('storyId') storyId: string,
    @Request() req: { user: { userId: string } },
  ) {
    return this.memory.listForStory(req.user.userId, storyId);
  }

  @Patch(':memoryId')
  update(
    @Param('memoryId') memoryId: string,
    @Body() dto: UpdateMemoryDto,
    @Request() req: { user: { userId: string } },
  ) {
    return this.memory.updateFact(req.user.userId, memoryId, dto.fact);
  }

  @Delete(':memoryId')
  remove(
    @Param('memoryId') memoryId: string,
    @Request() req: { user: { userId: string } },
  ) {
    return this.memory.deleteFact(req.user.userId, memoryId);
  }
}
