import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { AiChatContext, AiGeneratedTurn, AiProvider } from './ai-provider.interface';
import { PromptBuilderService } from './prompt-builder.service';

@Injectable()
export class GeminiAiProvider implements AiProvider {
  private readonly model = process.env.GEMINI_MODEL ?? 'gemini-2.5-flash';

  constructor(private readonly promptBuilder: PromptBuilderService) {}

  isConfigured(): boolean {
    return Boolean(process.env.GEMINI_API_KEY?.trim());
  }

  getModelName(): string {
    return this.model;
  }

  async generateTurn(context: AiChatContext): Promise<AiGeneratedTurn> {
    const apiKey = process.env.GEMINI_API_KEY?.trim();
    if (!apiKey) {
      throw new ServiceUnavailableException('Gemini API key is not configured');
    }

    const timeoutMs = process.env.GEMINI_TIMEOUT_MS
      ? Number(process.env.GEMINI_TIMEOUT_MS)
      : 30000;
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), timeoutMs);

    const systemPrompt = this.promptBuilder.buildSystemPrompt(context);
    const contents = [
      ...context.recentMessages.map((m) => ({
        role: m.role === 'assistant' ? 'model' : 'user',
        parts: [{ text: m.content }],
      })),
      { role: 'user', parts: [{ text: context.userMessage }] },
    ];

    try {
      const url = `https://generativelanguage.googleapis.com/v1beta/models/${this.model}:generateContent?key=${apiKey}`;
      const response = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        signal: controller.signal,
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: systemPrompt }] },
          contents,
          generationConfig: {
            responseMimeType: 'application/json',
            maxOutputTokens: 350,
          },
        }),
      });

      if (!response.ok) {
        throw new ServiceUnavailableException(
          `Gemini API returned HTTP ${response.status}`,
        );
      }

      const data = (await response.json()) as {
        candidates?: Array<{
          content?: { parts?: Array<{ text?: string }> };
        }>;
      };
      const rawText =
        data.candidates?.[0]?.content?.parts?.[0]?.text?.trim() ?? '';
      if (!rawText) {
        throw new ServiceUnavailableException('Empty Gemini response');
      }

      const parsed = JSON.parse(rawText) as Partial<AiGeneratedTurn>;
      return {
        narration: typeof parsed.narration === 'string' ? parsed.narration : '',
        dialogue: typeof parsed.dialogue === 'string' ? parsed.dialogue : '',
        choices: Array.isArray(parsed.choices)
          ? parsed.choices.filter((c): c is string => typeof c === 'string')
          : [],
        stateUpdates: parsed.stateUpdates,
      };
    } catch (err) {
      if (err instanceof ServiceUnavailableException) throw err;
      throw new ServiceUnavailableException('Gemini inference failed');
    } finally {
      clearTimeout(timeout);
    }
  }
}
