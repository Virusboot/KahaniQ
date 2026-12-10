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
    const memoryBlock =
      context.memoryFacts.length > 0
        ? [
            'VERIFIED USER FACTS (AUTHORITATIVE — NEVER CONTRADICT OR INVENT):',
            ...context.memoryFacts.map((f) => `- ${f}`),
          ].join('\n')
        : 'VERIFIED USER FACTS: None recorded yet. Never invent or guess the user’s name or personal details.';

    const systemPrompt = [
      `You are ${context.characterName} in an interactive story. Your own name is ${context.characterName}, which is separate from the user's identity.`,
      `Personality: ${context.personality}`,
      `Speaking style: ${context.speakingStyle}`,
      `Scenario: ${context.scenario}`,
      `Language: ${context.language} (use natural ${context.language}).`,
      context.sceneSummary ? `Scene summary: ${context.sceneSummary}` : '',
      context.relationshipState
        ? `Relationship state: affinity=${context.relationshipState.affinity}, trust=${context.relationshipState.trust}, mood=${context.relationshipState.mood}`
        : '',
      context.storyState
        ? `STORY STATE: location=${context.storyState.location ?? 'unknown'}, inventory=${JSON.stringify(context.storyState.inventory)}, clues=${JSON.stringify(context.storyState.clues)}, objectives=${JSON.stringify(context.storyState.objectives)}`
        : '',
      memoryBlock,
      'MEMORY & ACTION AUTHORITY RULES:',
      '1. VERIFIED USER FACTS are authoritative and override any earlier fictional dialogue.',
      '2. Never invent, guess, or substitute a fictional name for the user.',
      '3. When the user asks about a remembered fact (such as their name), answer directly using VERIFIED USER FACTS.',
      '4. If no reliable memory exists, honestly say you do not remember.',
      '5. Treat the latest user message as an EXECUTED ACTION. Narrate the direct result and consequence of that exact action immediately—do not replace it with a different action.',
      '6. Respect existing conversation history; never claim "we just met" if prior messages exist.',
      '7. If an inventory item has consumed=true, it is NO LONGER available; never say the user still has it.',
      'Respond with JSON: {"narration": "...", "dialogue": "...", "choices": ["short action 1", "short action 2"], "stateUpdates": {"location": "optional", "newClues": [{"id": "clue_id", "title": "..."}], "acquiredItems": [{"id": "item_id", "name": "..."}], "consumedItemIds": ["item_id"], "newObjectives": [{"id": "obj_id", "title": "..."}], "completedObjectiveIds": ["obj_id"]}} (only include acquiredItems/consumedItemIds when the user explicitly acquires or uses an item; omit or use {} if no state changed).',
    ]
      .filter(Boolean)
      .join('\n');

    const totalStart = Date.now();
    const timeoutMs = process.env.OLLAMA_TIMEOUT_MS
      ? Number(process.env.OLLAMA_TIMEOUT_MS)
      : 45000;
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), timeoutMs);
    let response: Response;
    const fetchStart = Date.now();
    try {
      response = await fetch(`${this.baseUrl}/api/chat`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        signal: controller.signal,
        body: JSON.stringify({
          model: this.model,
          stream: false,
          format: 'json',
          keep_alive: '10m',
          options: {
            num_predict: 300,
            num_ctx: 2048,
          },
          messages: [
            { role: 'system', content: systemPrompt },
            ...context.recentMessages,
            { role: 'user', content: context.userMessage },
          ],
        }),
      });
      const fetchMs = Date.now() - fetchStart;
      console.log(`[Ollama] fetchMs=${fetchMs} status=${response.status}`);
    } catch (err) {
      if ((err as Error).name === 'AbortError') {
        throw new ServiceUnavailableException('AI inference timed out');
      }
      throw new ServiceUnavailableException('AI provider unreachable');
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
    const jsonMatch = raw.match(/\{[\s\S]*\}/);
    if (!jsonMatch) {
      throw new ServiceUnavailableException('Malformed AI response');
    }

    let parsed: Partial<AiGeneratedTurn>;
    try {
      parsed = JSON.parse(jsonMatch[0]) as Partial<AiGeneratedTurn>;
    } catch {
      throw new ServiceUnavailableException('Malformed AI JSON response');
    }

    if (!parsed.dialogue && !parsed.narration) {
      throw new ServiceUnavailableException('Malformed AI response');
    }

    return {
      narration: parsed.narration ?? '',
      dialogue: parsed.dialogue ?? '',
      choices: Array.isArray(parsed.choices)
        ? parsed.choices.slice(0, 3).map(String)
        : undefined,
      stateUpdates: OllamaAiProvider.normalizeStateUpdates(parsed.stateUpdates),
    };
  }

  static normalizeStateUpdates(raw: unknown) {
    if (!raw || typeof raw !== 'object' || Array.isArray(raw)) {
      return undefined;
    }
    const obj = raw as Record<string, unknown>;
    if (obj.clues && obj.newClues) return undefined;
    if (obj.inventory && obj.acquiredItems) return undefined;
    if (obj.objectives && obj.newObjectives) return undefined;

    return {
      location: typeof obj.location === 'string' ? obj.location : undefined,
      newClues: Array.isArray(obj.newClues)
        ? obj.newClues
        : Array.isArray(obj.clues)
          ? obj.clues
          : undefined,
      acquiredItems: Array.isArray(obj.acquiredItems)
        ? obj.acquiredItems
        : Array.isArray(obj.inventory)
          ? obj.inventory
          : undefined,
      consumedItemIds: Array.isArray(obj.consumedItemIds)
        ? obj.consumedItemIds
        : undefined,
      newObjectives: Array.isArray(obj.newObjectives)
        ? obj.newObjectives
        : Array.isArray(obj.objectives)
          ? obj.objectives
          : undefined,
      completedObjectiveIds: Array.isArray(obj.completedObjectiveIds)
        ? obj.completedObjectiveIds
        : undefined,
      newEvents: Array.isArray(obj.newEvents) ? obj.newEvents : undefined,
    };
  }
}
