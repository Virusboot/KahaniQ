export interface AiChatContext {
  characterName: string;
  personality: string;
  speakingStyle: string;
  scenario: string;
  language: string;
  memoryFacts: string[];
  sceneSummary?: string;
  relationshipState?: { affinity: number; trust: number; mood: string };
  recentMessages: Array<{ role: 'user' | 'assistant'; content: string }>;
  userMessage: string;
}

export interface AiGeneratedTurn {
  narration: string;
  dialogue: string;
  choices?: string[];
}

export interface AiProvider {
  generateTurn(context: AiChatContext): Promise<AiGeneratedTurn>;
}
