import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import {
  AiChatContext,
  AiGeneratedTurn,
  AiProvider,
} from './ai-provider.interface';
import { PromptBuilderService } from './prompt-builder.service';

@Injectable()
export class OpenRouterAiProvider implements AiProvider {
  private readonly baseUrl =
    process.env.OPENROUTER_BASE_URL ?? 'https://openrouter.ai/api/v1';

  constructor(private readonly promptBuilder: PromptBuilderService) {}

  isConfigured(): boolean {
    return Boolean(process.env.OPENROUTER_API_KEY?.trim());
  }

  getCandidateModels(): string[] {
    return [
      process.env.OPENROUTER_PRIMARY_MODEL ?? 'google/gemma-4-26b-a4b-it:free',
      process.env.OPENROUTER_SECONDARY_MODEL ?? 'google/gemma-4-31b-it:free',
      process.env.OPENROUTER_FALLBACK_MODEL ?? 'meta/muse-ember-1.1:free',
    ].filter((m, idx, arr) => Boolean(m?.trim()) && arr.indexOf(m) === idx);
  }

  async generateTurn(context: AiChatContext): Promise<AiGeneratedTurn> {
    const apiKey = process.env.OPENROUTER_API_KEY?.trim();
    if (!apiKey) {
      throw new ServiceUnavailableException(
        'OpenRouter API key is not configured',
      );
    }

    const models = this.getCandidateModels();
    const systemPrompt = this.promptBuilder.buildSystemPrompt(context);
    const messages = [
      { role: 'system', content: systemPrompt },
      ...context.recentMessages,
      { role: 'user', content: context.userMessage },
    ];

    let lastError: unknown;
    for (const model of models) {
      try {
        return await this.callModel(apiKey, model, messages);
      } catch (err) {
        lastError = err;
      }
    }

    if (lastError instanceof ServiceUnavailableException) {
      throw lastError;
    }
    throw new ServiceUnavailableException('OpenRouter inference failed');
  }

  private async callModel(
    apiKey: string,
    model: string,
    messages: Array<{ role: string; content: string }>,
  ): Promise<AiGeneratedTurn> {
    const timeoutMs = process.env.OPENROUTER_TIMEOUT_MS
      ? Number(process.env.OPENROUTER_TIMEOUT_MS)
      : 30000;
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), timeoutMs);
    const start = Date.now();

    try {
      const response = await fetch(`${this.baseUrl}/chat/completions`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${apiKey}`,
        },
        signal: controller.signal,
        body: JSON.stringify({
          model,
          messages,
          max_tokens: 800,
        }),
      });

      if (!response.ok) {
        console.warn(
          `[OpenRouter] model=${model} status=${response.status} durationMs=${Date.now() - start}`,
        );
        throw new ServiceUnavailableException(
          `OpenRouter HTTP ${response.status} for ${model}`,
        );
      }

      const data = (await response.json()) as {
        error?: { message?: string; code?: number };
        choices?: Array<{
          finish_reason?: string;
          message?: { content?: string | null } | null;
        }> | null;
        usage?: {
          prompt_tokens?: number;
          completion_tokens?: number;
        };
      };
      if (data?.error) {
        console.warn(
          `[OpenRouter] model=${model} providerError=${data.error.code ?? 'unknown'} durationMs=${Date.now() - start}`,
        );
        throw new ServiceUnavailableException('OpenRouter provider error');
      }
      const firstChoice = Array.isArray(data?.choices) ? data.choices[0] : null;
      let raw = firstChoice?.message?.content?.trim() ?? '';
      if (!raw) {
        console.warn(
          `[OpenRouter] model=${model} status=${response.status} emptyContent finish_reason=${firstChoice?.finish_reason ?? 'unknown'} usage=${JSON.stringify(data?.usage ?? {})} durationMs=${Date.now() - start}`,
        );
        throw new ServiceUnavailableException('Empty OpenRouter response');
      }

      raw = raw.replace(/^```(?:json)?\s*/i, '').replace(/\s*```$/i, '').trim();
      let parsed: Partial<AiGeneratedTurn>;
      try {
        parsed = JSON.parse(raw) as Partial<AiGeneratedTurn>;
      } catch {
        const jsonMatch = raw.match(/\{[\s\S]*\}/);
        if (jsonMatch) {
          parsed = JSON.parse(jsonMatch[0]) as Partial<AiGeneratedTurn>;
        } else {
          parsed = { narration: '', dialogue: raw, choices: [] };
        }
      }
      const narration = typeof parsed.narration === 'string' ? parsed.narration.trim() : '';
      const dialogue = typeof parsed.dialogue === 'string' ? parsed.dialogue.trim() : '';
      if (!narration && !dialogue) {
        throw new ServiceUnavailableException('Empty narration and dialogue');
      }
      console.log(
        `[OpenRouter] model=${model} status=${response.status} durationMs=${Date.now() - start}`,
      );
      return {
        narration,
        dialogue,
        choices: Array.isArray(parsed.choices)
          ? parsed.choices.filter((c): c is string => typeof c === 'string')
          : [],
        stateUpdates: parsed.stateUpdates,
      };
    } catch (err) {
      if (err instanceof ServiceUnavailableException) throw err;
      const msg = err instanceof Error ? err.message : 'Unknown error';
      console.warn(
        `[OpenRouter] model=${model} error=${msg.slice(0, 120)} durationMs=${Date.now() - start}`,
      );
      throw new ServiceUnavailableException('OpenRouter request failed');
    } finally {
      clearTimeout(timeout);
    }
  }
}
