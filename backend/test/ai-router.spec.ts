import { ServiceUnavailableException } from '@nestjs/common';
import { AiRouterService } from '../src/ai/ai-router.service';
import { PROMPT_VERSION, PromptBuilderService } from '../src/ai/prompt-builder.service';

describe('AiRouterService & PromptBuilderService', () => {
  const sampleContext = {
    characterName: 'Elena',
    personality: 'Observant, cautious',
    speakingStyle: 'Concise and grounded',
    scenario: 'Old Library at midnight',
    language: 'Hinglish',
    memoryFacts: ["User's name is Ananya"],
    relationshipState: { affinity: 10, trust: 8, mood: 'curious' },
    recentMessages: [],
    userMessage: 'Hello Elena',
  };

  afterEach(() => {
    delete process.env.AI_ROUTING_MODE;
    delete process.env.AI_KILL_SWITCH;
    delete process.env.AI_MONTHLY_BUDGET_INR;
  });

  it('PromptBuilderService builds versioned prompt with character, memory, and language', () => {
    const builder = new PromptBuilderService();
    const prompt = builder.buildSystemPrompt(sampleContext);
    expect(prompt).toContain(PROMPT_VERSION);
    expect(prompt).toContain('Elena');
    expect(prompt).toContain("User's name is Ananya");
    expect(prompt).toContain('Story Language: Hindi (Primary)');
    expect(prompt).toContain('affinity=10, trust=8, mood=curious');

    const enPrompt = builder.buildSystemPrompt({ ...sampleContext, language: 'English' });
    expect(enPrompt).toContain('Story Language: English');
  });

  it('FREE mode uses OpenRouter and never calls GeminiAiProvider or Ollama', async () => {
    process.env.AI_ROUTING_MODE = 'FREE';
    const mockPrisma: any = {
      aiUsageLog: { create: jest.fn().mockResolvedValue({}) },
    };
    const mockOllama: any = {
      generateTurn: jest.fn(),
    };
    const mockGemini: any = {
      generateTurn: jest.fn(),
      isConfigured: jest.fn().mockReturnValue(true),
      getModelName: jest.fn().mockReturnValue('gemini-2.5-flash'),
    };
    const mockOpenRouter: any = {
      isConfigured: jest.fn().mockReturnValue(true),
      getCandidateModels: jest.fn().mockReturnValue(['nvidia/nemotron-3-ultra-550b-a55b:free']),
      generateTurn: jest.fn().mockResolvedValue({
        narration: 'Elena nods.',
        dialogue: 'Welcome back.',
      }),
    };

    const router = new AiRouterService(mockPrisma, mockOllama, mockGemini, mockOpenRouter);
    const res = await router.generateTurn(sampleContext, 'u1');
    expect(res.dialogue).toBe('Welcome back.');
    expect(mockOpenRouter.generateTurn).toHaveBeenCalledTimes(1);
    expect(mockOllama.generateTurn).not.toHaveBeenCalled();
    expect(mockGemini.generateTurn).not.toHaveBeenCalled();
  });

  it('AI_KILL_SWITCH=true blocks generation immediately', async () => {
    process.env.AI_KILL_SWITCH = 'true';
    const router = new AiRouterService({} as any, {} as any, {} as any);
    await expect(router.generateTurn(sampleContext, 'u1')).rejects.toThrow(
      ServiceUnavailableException,
    );
  });

  it('PAID mode blocks requests when monthly budget is exhausted', async () => {
    process.env.AI_ROUTING_MODE = 'PAID';
    process.env.AI_MONTHLY_BUDGET_INR = '500';
    const mockPrisma: any = {
      aiUsageLog: {
        aggregate: jest.fn().mockResolvedValue({ _sum: { estimatedCostInr: 500 } }),
        create: jest.fn().mockResolvedValue({}),
      },
    };
    const mockGemini: any = {
      generateTurn: jest.fn(),
      getModelName: jest.fn().mockReturnValue('gemini-2.5-flash'),
    };
    const router = new AiRouterService(mockPrisma, {} as any, mockGemini);
    await expect(router.generateTurn(sampleContext, 'u1')).rejects.toThrow(
      ServiceUnavailableException,
    );
    expect(mockGemini.generateTurn).not.toHaveBeenCalled();
  });

  it('FREE mode throws ServiceUnavailableException when OpenRouter fails (no Ollama fallback)', async () => {
    process.env.AI_ROUTING_MODE = 'FREE';
    const mockPrisma: any = {
      aiUsageLog: { create: jest.fn().mockResolvedValue({}) },
    };
    const mockOllama: any = {
      generateTurn: jest.fn(),
    };
    const mockOpenRouter: any = {
      isConfigured: jest.fn().mockReturnValue(true),
      getCandidateModels: jest.fn().mockReturnValue(['nvidia/nemotron-3-ultra-550b-a55b:free']),
      generateTurn: jest.fn().mockRejectedValue(new ServiceUnavailableException('Rate limited')),
    };

    const router = new AiRouterService(mockPrisma, mockOllama, {} as any, mockOpenRouter);
    await expect(router.generateTurn(sampleContext, 'u1')).rejects.toThrow(
      ServiceUnavailableException,
    );
    expect(mockOpenRouter.generateTurn).toHaveBeenCalledTimes(1);
    expect(mockOllama.generateTurn).not.toHaveBeenCalled();
  });
});
