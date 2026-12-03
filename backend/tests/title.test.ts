import { describe, expect, it } from 'vitest';
import { titleForLevel } from '../src/utils/title';

describe('level title progression', () => {
  it.each([[1, 'Newbie'], [5, 'Anime Rookie'], [10, 'Anime Explorer'], [20, 'Otaku'], [50, 'Legendary Otaku'], [90, 'Grandmaster'], [100, 'Anime God']])('assigns level %i to %s', (level, expected) => {
    expect(titleForLevel(Number(level))).toBe(expected);
  });
});
