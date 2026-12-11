import { ProposedStateUpdates } from '../story-state/story-state.service';

export interface AiChatContext {
  characterName: string;
  personality: string;
  speakingStyle: string;
  scenario: string;
  language: string;
  memoryFacts: string[];
  sceneSummary?: string;
  relationshipState?: { affinity: number; trust: number; mood: string };
  emotionState?: { emotions: Record<string, number>; dominantEmotions: string[] };
  presentCharacters?: string[];
  characterRelationships?: string[];
  storyState?: {
    location: string | null;
    clues: unknown;
    inventory: unknown;
    objectives: unknown;
  };
  currentChapterTitle?: string;
  currentSceneTitle?: string;
  currentSceneDescription?: string;
  activeObjectives?: Array<{ title: string; status: string }>;
  recentEvents?: string[];
  recentMessages: Array<{ role: 'user' | 'assistant'; content: string }>;
  userMessage: string;
}

export interface AiGeneratedTurn {
  narration: string;
  dialogue: string;
  choices?: string[];
  stateUpdates?: ProposedStateUpdates;
}

export interface AiProvider {
  generateTurn(context: AiChatContext): Promise<AiGeneratedTurn>;
}
