export function titleForLevel(level: number): string {
  if (level === 100) return 'Anime God';
  const tiers: [number, string][] = [[90, 'Grandmaster'], [80, 'Anime Legend'], [70, 'Eternal Watcher'], [60, 'Mythic'], [50, 'Legendary Otaku'], [40, 'Anime Master'], [30, 'Elite Otaku'], [20, 'Otaku'], [10, 'Anime Explorer'], [5, 'Anime Rookie'], [1, 'Newbie']];
  return tiers.find(([minimum]) => level >= minimum)?.[1] ?? 'Newbie';
}
