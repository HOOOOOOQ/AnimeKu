import { describe, expect, it } from 'vitest';
import { qualifiesForEpisodeXp, XP_PER_EPISODE } from '../src/utils/watch-reward';

describe('episode reward eligibility', () => {
  it('requires at least 80 percent progress and a positive duration', () => {
    expect(qualifiesForEpisodeXp(0.79, 1200)).toBe(false);
    expect(qualifiesForEpisodeXp(0.8, 1200)).toBe(true);
    expect(qualifiesForEpisodeXp(1, 1200)).toBe(true);
    expect(qualifiesForEpisodeXp(0.9, 0)).toBe(false);
  });
  it('rejects invalid client progress and caps one episode reward', () => {
    expect(qualifiesForEpisodeXp(Number.NaN, 1200)).toBe(false);
    expect(qualifiesForEpisodeXp(1.2, 1200)).toBe(false);
    expect(XP_PER_EPISODE).toBe(25);
  });
});
