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
      context.language.trim().toLowerCase() === 'english'
        ? `Story Language: English. Narration and dialogue MUST be in natural English. Do not translate English stories into Hindi.`
        : `Story Language: Hindi (Primary) / Natural Hinglish (Roman Hindi). Write vivid, cinematic *action narration* in natural Hinglish and punchy, emotional dialogue (e.g. Character: "Dialogue"). React directly and dramatically to the user's actions, wit, and tone. Avoid robotic translations.`,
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

    if (context.emotionState && context.emotionState.dominantEmotions.length > 0) {
      sections.push(
        `Current Emotional State (0-100): dominant=${context.emotionState.dominantEmotions.join(', ')}, intensities=${JSON.stringify(context.emotionState.emotions)}. Express these emotions naturally through tone and behaviour.`,
      );
    }

    if (context.presentCharacters?.length) {
      sections.push(
        `Characters Present in Scene: ${context.presentCharacters.join(', ')}. Only present characters can witness or react to this conversation.`,
      );
    }

    if (context.characterRelationships?.length) {
      sections.push(
        `Character-to-Character Dynamics:\n- ${context.characterRelationships.join('\n- ')}`,
      );
    }
      sections.push(
        `Current Emotional State (0-100): dominant=${context.emotionState.dominantEmotions.join(', ')}, intensities=${JSON.stringify(context.emotionState.emotions)}. Express these emotions naturally through tone and behaviour.`,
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
      const parts: string[] = [];
      if (context.storyState.location) {
        parts.push(`location=${context.storyState.location}`);
      }
      if (Array.isArray(context.storyState.inventory) && context.storyState.inventory.length > 0) {
        parts.push(`inventory=${JSON.stringify(context.storyState.inventory)}`);
      }
      if (Array.isArray(context.storyState.clues) && context.storyState.clues.length > 0) {
        parts.push(`clues=${JSON.stringify(context.storyState.clues)}`);
      }
      if (parts.length > 0) {
        sections.push(`Authoritative Story State: ${parts.join(', ')}`);
      }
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
