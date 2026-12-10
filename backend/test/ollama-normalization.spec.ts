import { OllamaAiProvider } from '../src/ai/ollama-ai.provider';

describe('OllamaAiProvider.normalizeStateUpdates', () => {
  it('maps clues alias to newClues when canonical key is absent', () => {
    const normalized = OllamaAiProvider.normalizeStateUpdates({
      clues: [{ id: 'c1', title: 'Silver Key' }],
    });
    expect(normalized?.newClues).toEqual([{ id: 'c1', title: 'Silver Key' }]);
  });

  it('rejects conflicting canonical and alias keys', () => {
    const normalized = OllamaAiProvider.normalizeStateUpdates({
      clues: [{ id: 'c1', title: 'A' }],
      newClues: [{ id: 'c2', title: 'B' }],
    });
    expect(normalized).toBeUndefined();
  });
});
