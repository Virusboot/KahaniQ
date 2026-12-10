import { Injectable } from '@nestjs/common';
import { AiChatContext } from './ai-provider.interface';

export const PROMPT_VERSION = 'v2.0';

@Injectable()
export class PromptBuilderService {
  buildSystemPrompt(context: AiChatContext): string {
    const sections: string[] = [
      `[PromptVersion: ${PROMPT_VERSION}]`,
      `You are ${context.characterName}.`,
      `Personality: ${context.personality}`,
      `Speaking Style: ${context.speakingStyle}`,
      `Scenario: ${context.scenario}`,
      `Language Preference: ${context.language}. Match the user's language naturally (English, Hindi, or Hinglish). Do not force Hindi if the user writes in English.`,
    ];

    if (context.currentChapterTitle || context.currentSceneTitle) {
      sections.push(
        `Current Story Position: ${[
          context.currentChapterTitle,
          context.currentSceneTitle,
        ]
          .filter(Boolean)
          .join(' — ')}`,
      );
    }

    if (context.relationshipState) {
      const r = context.relationshipState;
      sections.push(
        `Relationship State: affinity=${r.affinity}, trust=${r.trust}, mood=${r.mood}. Adapt tone naturally.`,
      );
    }

    if (context.memoryFacts.length > 0) {
      sections.push(
        `Authoritative User Memories (never contradict or invent):\n- ${context.memoryFacts.slice(0, 8).join('\n- ')}`,
      );
    }

    if (context.sceneSummary) {
      sections.push(`Recent Story Summary: ${context.sceneSummary}`);
    }

    if (context.storyState) {
      sections.push(
        `Authoritative Story State: location=${context.storyState.location ?? 'unknown'}, ` +
          `inventory=${JSON.stringify(context.storyState.inventory ?? [])}, ` +
          `clues=${JSON.stringify(context.storyState.clues ?? [])}`,
      );
    }

    if (context.activeObjectives?.length) {
      sections.push(
        `Active Objectives: ${context.activeObjectives
          .map((o) => `${o.title} (${o.status})`)
          .join(', ')}`,
      );
    }

    sections.push(
      `Rules: Stay in character. Do not repeat introductions. Keep responses concise, engaging, and grounded. ` +
        `Return valid JSON with keys: narration (string), dialogue (string), choices (string[]), stateUpdates (optional object).`,
    );

    return sections.join('\n\n');
  }
}
