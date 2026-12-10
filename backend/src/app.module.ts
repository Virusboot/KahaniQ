import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { JwtModule } from '@nestjs/jwt';
import { PassportModule } from '@nestjs/passport';
import { AiRouterService } from './ai/ai-router.service';
import { GeminiAiProvider } from './ai/gemini-ai.provider';
import { OllamaAiProvider } from './ai/ollama-ai.provider';
import { OpenRouterAiProvider } from './ai/openrouter-ai.provider';
import { PromptBuilderService } from './ai/prompt-builder.service';
import { AuthController } from './auth/auth.controller';
import { AuthService } from './auth/auth.service';
import { JwtStrategy } from './auth/jwt.strategy';
import { ChatController } from './chat/chat.controller';
import { ChatService } from './chat/chat.service';
import { HealthController } from './health/health.controller';
import { MemoryController } from './memory/memory.controller';
import { MemoryService } from './memory/memory.service';
import { PrismaService } from './prisma/prisma.service';
import { StoryStateController } from './story-state/story-state.controller';
import { StoryStateService } from './story-state/story-state.service';
import { ObjectiveProgressionService } from './story-engine/objective-progression.service';
import { StoryEngineController } from './story-engine/story-engine.controller';
import { StoryEngineService } from './story-engine/story-engine.service';
import { CharactersController } from './stories/characters.controller';
import { CreatorsController } from './stories/creators.controller';
import { StoriesController } from './stories/stories.controller';
import { WalletController } from './wallet/wallet.controller';
import { WalletService } from './wallet/wallet.service';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PassportModule,
    JwtModule.register({
      secret: process.env.JWT_SECRET ?? 'dev-only-change-in-prod',
      signOptions: { expiresIn: '7d' },
    }),
  ],
  controllers: [
    HealthController,
    AuthController,
    StoriesController,
    CharactersController,
    CreatorsController,
    ChatController,
    WalletController,
    MemoryController,
    StoryStateController,
    StoryEngineController,
  ],
  providers: [
    PrismaService,
    AuthService,
    JwtStrategy,
    PromptBuilderService,
    OllamaAiProvider,
    GeminiAiProvider,
    OpenRouterAiProvider,
    AiRouterService,
    WalletService,
    ChatService,
    MemoryService,
    StoryStateService,
    ObjectiveProgressionService,
    StoryEngineService,
  ],
})
export class AppModule {}
