import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import {
  AiChatContext,
  AiGeneratedTurn,
  AiProvider,
} from './ai-provider.interface';

@Injectable()
export class OllamaAiProvider implements AiProvider {
  private readonly baseUrl =
    process.env.OLLAMA_BASE_URL ?? 'http://localhost:11434';
  private readonly model = process.env.OLLAMA_MODEL ?? 'llama3.1';

  async generateTurn(context: AiChatContext): Promise<AiGeneratedTurn> {
    const systemPrompt = [
      `You are ${context.characterName} in an interactive story.`,
      `Personality: ${context.personality}`,
      `Speaking style: ${context.speakingStyle}`,
      `Scenario: ${context.scenario}`,
      `Language: ${context.language} (use natural ${context.language}).`,
      context.sceneSummary ? `Scene summary: ${context.sceneSummary}` : '',
      context.memoryFacts.length > 0
        ? `Remembered facts: ${context.memoryFacts.join('; ')}`
        : '',
      'Respond with JSON: {"narration": "...", "dialogue": "..."}',
    ]
      .filter(Boolean)
      .join('\n');

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 15000);
    let response: Response;
    try {
      response = await fetch(`${this.baseUrl}/api/chat`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        signal: controller.signal,
        body: JSON.stringify({
          model: this.model,
          stream: false,
          format: 'json',
          messages: [
            { role: 'system', content: systemPrompt },
            ...context.recentMessages,
            { role: 'user', content: context.userMessage },
          ],
        }),
      });
    } finally {
      clearTimeout(timeout);
    }

    if (!response.ok) {
      throw new ServiceUnavailableException(
        `AI provider failed with status ${response.status}`,
      );
    }

    const data = (await response.json()) as {
      message?: { content?: string };
    };
    const raw = data.message?.content ?? '';
    const parsed = JSON.parse(raw) as Partial<AiGeneratedTurn>;

    if (!parsed.narration || !parsed.dialogue) {
      throw new ServiceUnavailableException('Malformed AI response');
    }

    return {
      narration: parsed.narration,
      dialogue: parsed.dialogue,
    };
  }
}
