import { EmotionEngineService } from '../src/emotion/emotion-engine.service';

describe('EmotionEngineService', () => {
  const service = new EmotionEngineService({} as any);

  it('supports simultaneous emotions (e.g. anger coexisting with attraction)', () => {
    const initial = { anger: 60, attraction: 55, sadness: 20 };
    const res = service.computeNextEmotions(initial, 'Let us talk.');
    expect(res.emotions.anger).toBe(60);
    expect(res.emotions.attraction).toBe(55);
    expect(res.dominantEmotions).toContain('anger');
    expect(res.dominantEmotions).toContain('attraction');
  });

  it('increases anger/resentment on betrayal and gradually reduces anger on apology', () => {
    const afterBetrayal = service.computeNextEmotions(
      { calmness: 40, anger: 0 },
      'Tumne mujhe dhokha diya, you lied!',
    );
    expect(afterBetrayal.emotions.anger).toBe(25);
    expect(afterBetrayal.emotions.resentment).toBe(20);
    expect(afterBetrayal.emotions.suspicion).toBe(20);

    const afterApology = service.computeNextEmotions(
      afterBetrayal.emotions,
      'I am really sorry, maaf kar do.',
    );
    expect(afterApology.emotions.anger).toBe(10);
    expect(afterApology.emotions.relief).toBe(15);
  });
});
