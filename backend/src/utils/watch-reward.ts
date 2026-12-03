export const XP_PER_EPISODE = 25;
export const COMPLETION_THRESHOLD = 0.8;
export function qualifiesForEpisodeXp(progress: number, durationSeconds: number): boolean {
  return Number.isFinite(progress) && Number.isFinite(durationSeconds) && durationSeconds > 0 && progress >= COMPLETION_THRESHOLD && progress <= 1;
}
