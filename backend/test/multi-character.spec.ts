import { MultiCharacterService } from '../src/multi-character/multi-character.service';

describe('MultiCharacterService', () => {
  it('enforces directional relationships and evolves independently on betrayal vs help', async () => {
    const store = new Map<string, any>();
    const mockPrisma: any = {
      characterRelationship: {
        findUnique: jest.fn().mockImplementation(async ({ where }) => {
          const k = `${where.storyId_fromCharacterId_toCharacterId.fromCharacterId}->${where.storyId_fromCharacterId_toCharacterId.toCharacterId}`;
          return store.get(k) ?? null;
        }),
        create: jest.fn().mockImplementation(async ({ data }) => {
          const rec = {
            trust: 50,
            respect: 50,
            rivalry: 0,
            friendship: 50,
            resentment: 0,
            notes: '',
            ...data,
          };
          store.set(`${data.fromCharacterId}->${data.toCharacterId}`, rec);
          return rec;
        }),
        update: jest.fn().mockImplementation(async ({ where, data }) => {
          const k = `${where.storyId_fromCharacterId_toCharacterId.fromCharacterId}->${where.storyId_fromCharacterId_toCharacterId.toCharacterId}`;
          const updated = { ...store.get(k), ...data };
          store.set(k, updated);
          return updated;
        }),
      },
    };

    const service = new MultiCharacterService(mockPrisma);

    // A trusts B after help, while B betrays A's trust later without mutating A->B unless targeted
    const aToB = await service.applyRelationshipEvent('s1', 'charA', 'charB', 'CHARACTER_HELPED');
    expect(aToB.trust).toBe(62);
    expect(aToB.friendship).toBe(60);

    const bToA = await service.applyRelationshipEvent('s1', 'charB', 'charA', 'CHARACTER_BETRAYED');
    expect(bToA.trust).toBe(25);
    expect(bToA.resentment).toBe(25);

    // A->B remains independent from B->A
    const checkAToB = await service.getOrCreateRelationship('s1', 'charA', 'charB');
    expect(checkAToB.trust).toBe(62);
  });

  it('enforces scene presence and knowledge boundaries', () => {
    const service = new MultiCharacterService({} as any);
    const all = [
      { id: 'c1', name: 'Isha' },
      { id: 'c2', name: 'Vivaan' },
      { id: 'c3', name: 'Riya' },
    ];
    const present = service.filterPresentCharacters(all, ['Isha', 'Vivaan']);
    expect(present.map((c) => c.name)).toEqual(['Isha', 'Vivaan']);
  });
});
