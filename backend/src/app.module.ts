import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { APP_GUARD } from '@nestjs/core';
import { JwtModule } from '@nestjs/jwt';
import { PassportModule } from '@nestjs/passport';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { getValidatedJwtSecret } from './auth/jwt-config';
import { validateRateLimitConfig } from './auth/throttler-config';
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
import { EmotionEngineService } from './emotion/emotion-engine.service';
import { MultiCharacterService } from './multi-character/multi-character.service';
import { HealthController } from './health/health.controller';
import { MemoryController } from './memory/memory.controller';
import { MemoryService } from './memory/memory.service';
import { PrismaService } from './prisma/prisma.service';
import { StoryStateController } from './story-state/story-state.controller';
import { StoryStateService } from './story-state/story-state.service';
import { ObjectiveProgressionService } from './story-engine/objective-progression.service';
import { StoryContinuityService } from './story-engine/story-continuity.service';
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
    ThrottlerModule.forRootAsync({
      useFactory: () => {
        validateRateLimitConfig();
        return [
          {
            ttl: Number(process.env.THROTTLE_TTL_MS ?? 60000),
            limit: Number(process.env.THROTTLE_LIMIT ?? 60),
          },
        ];
      },
    }),
    PassportModule,
    JwtModule.register({
      secret: getValidatedJwtSecret(),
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
    { provide: APP_GUARD, useClass: ThrottlerGuard },
    PrismaService,
    AuthService,
    JwtStrategy,
    PromptBuilderService,
    OllamaAiProvider,
    GeminiAiProvider,
    OpenRouterAiProvider,
    AiRouterService,
    WalletService,
    EmotionEngineService,
    MultiCharacterService,
    ChatService,
    MemoryService,
    StoryStateService,
    ObjectiveProgressionService,
    StoryContinuityService,
    StoryEngineService,
  ],
})
export class AppModule {}
