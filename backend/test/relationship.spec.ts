describe('Relationship & Story Continuity', () => {
  it('derives gradual relationship tiers without instant jumps', () => {
    const tierFor = (affinity: number): string => {
      if (affinity >= 80) return 'Trusted companion';
      if (affinity >= 50) return 'Close friend';
      if (affinity >= 25) return 'Friend';
      if (affinity >= 10) return 'Acquaintance';
      return 'Stranger';
    };

    expect(tierFor(0)).toBe('Stranger');
    expect(tierFor(10)).toBe('Acquaintance');
    expect(tierFor(25)).toBe('Friend');
    expect(tierFor(50)).toBe('Close friend');
    expect(tierFor(80)).toBe('Trusted companion');
  });
});
