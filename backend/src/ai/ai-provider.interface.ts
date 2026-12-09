export interface AiChatContext {
  characterName: string;
  personality: string;
  speakingStyle: string;
  scenario: string;
  language: string;
  memoryFacts: string[];
  sceneSummary?: string;
  recentMessages: Array<{ role: 'user' | 'assistant'; content: string }>;
  userMessage: string;
}

export interface AiGeneratedTurn {
  narration: string;
  dialogue: string;
}

export interface AiProvider {
  generateTurn(context: AiChatContext): Promise<AiGeneratedTurn>;
}
