import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AiChatContext, AiGeneratedTurn, AiProvider } from './ai-provider.interface';
import { GeminiAiProvider } from './gemini-ai.provider';
import { OllamaAiProvider } from './ollama-ai.provider';
import { OpenRouterAiProvider } from './openrouter-ai.provider';

export type AiRoutingMode = 'FREE' | 'PAID' | 'AUTO';

@Injectable()
export class AiRouterService implements AiProvider {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ollama: OllamaAiProvider,
    private readonly gemini: GeminiAiProvider,
    private readonly openRouter?: OpenRouterAiProvider,
  ) {}

  getRoutingMode(): AiRoutingMode {
    const raw = (
      process.env.AI_ROUTING_MODE ??
      process.env.AI_PROVIDER_MODE ??
      'FREE'
    ).toUpperCase();
    if (raw === 'PAID' || raw === 'AUTO') return raw;
    return 'FREE';
  }

  isKillSwitchEnabled(): boolean {
    return process.env.AI_KILL_SWITCH === 'true';
  }

  getMonthlyBudgetInr(): number {
    const raw = Number(process.env.AI_MONTHLY_BUDGET_INR ?? 500);
    return Number.isFinite(raw) && raw >= 0 ? raw : 500;
  }

  async getCurrentMonthSpendInr(): Promise<number> {
    const now = new Date();
    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1);
    const agg = await this.prisma.aiUsageLog.aggregate({
      where: { createdAt: { gte: monthStart } },
      _sum: { estimatedCostInr: true },
    });
    return agg._sum.estimatedCostInr ?? 0;
  }

  async generateTurn(
    context: AiChatContext,
    userId?: string,
  ): Promise<AiGeneratedTurn> {
    if (this.isKillSwitchEnabled()) {
      throw new ServiceUnavailableException(
        'AI generation is temporarily disabled by kill switch',
      );
    }

    const mode = this.getRoutingMode();
    const start = Date.now();
    let providerName = 'ollama';
    let modelName = process.env.OLLAMA_MODEL ?? 'llama3.2:3b';
    let estimatedCostInr = 0;

    try {
      let result: AiGeneratedTurn;

      if (mode === 'FREE') {
        // FREE mode never calls a paid provider automatically.
        if (this.openRouter?.isConfigured()) {
          try {
            providerName = 'openrouter';
            modelName =
              this.openRouter.getCandidateModels()[0] ?? 'openrouter-free';
            result = await this.openRouter.generateTurn(context);
          } catch {
            providerName = 'ollama';
            modelName = process.env.OLLAMA_MODEL ?? 'llama3.2:3b';
            result = await this.ollama.generateTurn(context);
          }
        } else {
          result = await this.ollama.generateTurn(context);
        }
      } else if (mode === 'PAID') {
        const spend = await this.getCurrentMonthSpendInr();
        if (spend >= this.getMonthlyBudgetInr()) {
          throw new ServiceUnavailableException(
            'Monthly AI spending budget exhausted',
          );
        }
        providerName = 'gemini';
        modelName = this.gemini.getModelName();
        estimatedCostInr = 0.05; // Conservative estimated INR per turn
        result = await this.gemini.generateTurn(context);
      } else {
        // AUTO: check budget & availability; fall back to free Ollama.
        const spend = await this.getCurrentMonthSpendInr();
        if (
          this.gemini.isConfigured() &&
          spend < this.getMonthlyBudgetInr()
        ) {
          providerName = 'gemini';
          modelName = this.gemini.getModelName();
          estimatedCostInr = 0.05;
          result = await this.gemini.generateTurn(context);
        } else {
          result = await this.ollama.generateTurn(context);
        }
      }

      await this.logUsage({
        userId,
        provider: providerName,
        model: modelName,
        routingMode: mode,
        durationMs: Date.now() - start,
        status: 'SUCCESS',
        estimatedCostInr,
      });

      return result;
    } catch (err) {
      await this.logUsage({
        userId,
        provider: providerName,
        model: modelName,
        routingMode: mode,
        durationMs: Date.now() - start,
        status: 'FAILED',
        estimatedCostInr: 0,
      });
      throw err;
    }
  }

  private async logUsage(data: {
    userId?: string;
    provider: string;
    model: string;
    routingMode: string;
    durationMs: number;
    status: string;
    estimatedCostInr: number;
  }): Promise<void> {
    try {
      await this.prisma.aiUsageLog.create({ data });
    } catch {
      // Usage logging must never break chat responses
    }
  }
}
