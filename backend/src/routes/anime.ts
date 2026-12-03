import { Router } from 'express';
import axios from 'axios';
import { z } from 'zod';
import { env } from '../config/env';
import { Anime } from '../models';

export const animeRouter = Router();
const allowed = new Set(['search', 'details', 'stream', 'ongoing', 'completed', 'popular', 'schedule']);
animeRouter.get('/', async (req, res, next) => {
  try {
    const keys = Object.keys(req.query).filter((key) => key !== 'page');
    if (keys.length !== 1 || !allowed.has(keys[0])) { res.status(400).json({ error: 'Use one supported anime query: search, details, stream, ongoing, completed, popular, or schedule' }); return; }
    const query = keys[0];
    const value = query === 'ongoing' || query === 'completed' || query === 'popular' || query === 'schedule' ? '1' : z.string().trim().min(1).max(1000).parse(req.query[query]);
    const params = new URLSearchParams({ [query]: value });
    if (['ongoing', 'completed', 'popular'].includes(query)) params.set('page', String(z.coerce.number().int().min(1).max(500).catch(1).parse(req.query.page)));
    const upstream = await axios.get(`${env.API_BASE_URL}?${params.toString()}`, { timeout: 15_000, maxContentLength: 5 * 1024 * 1024, headers: { Accept: 'application/json' } });
    await cacheAnimeResponse(query, value, upstream.data);
    res.setHeader('Cache-Control', query === 'search' || query === 'stream' ? 'no-store' : 'public, max-age=120');
    res.status(upstream.status).json(upstream.data);
  } catch (error) {
    if (axios.isAxiosError(error)) { res.status(error.response?.status === 404 ? 404 : 502).json({ error: 'Anime catalog is temporarily unavailable', detail: env.NODE_ENV === 'development' ? error.message : undefined }); return; }
    next(error);
  }
});

async function cacheAnimeResponse(query: string, queryValue: string, payload: unknown): Promise<void> {
  if (!payload || typeof payload !== 'object') return;
  const envelope = payload as Record<string, unknown>;
  const root = envelope.data && typeof envelope.data === 'object' ? envelope.data as Record<string, unknown> : envelope;
  const candidates: Record<string, unknown>[] = [];
  if (query === 'details') candidates.push(root);
  else {
    const source = query === 'schedule' ? root.schedule : query === 'search' ? root.results ?? envelope.results : root.animeList;
    if (Array.isArray(source)) {
      for (const item of source) if (item && typeof item === 'object') {
        const entry = item as Record<string, unknown>;
        const nested = entry.animeList ?? entry.items ?? entry.list;
        if (Array.isArray(nested)) candidates.push(...nested.filter((value): value is Record<string, unknown> => Boolean(value) && typeof value === 'object'));
        else candidates.push(entry);
      }
    } else if (source && typeof source === 'object') {
      for (const group of Object.values(source as Record<string, unknown>)) {
        if (Array.isArray(group)) candidates.push(...group.filter((value): value is Record<string, unknown> => Boolean(value) && typeof value === 'object'));
        else if (group && typeof group === 'object') {
          const nested = (group as Record<string, unknown>).animeList ?? (group as Record<string, unknown>).items ?? (group as Record<string, unknown>).list;
          if (Array.isArray(nested)) candidates.push(...nested.filter((value): value is Record<string, unknown> => Boolean(value) && typeof value === 'object'));
        }
      }
    }
  }
  const operations = candidates.map((entry) => {
    const title = entry.title ?? entry.name;
    const animeUrl = entry.link ?? entry.url ?? entry.animeUrl ?? (query === 'details' ? queryValue : undefined);
    if (typeof title !== 'string' || typeof animeUrl !== 'string' || !animeUrl.startsWith('https://')) return null;
    return { updateOne: { filter: { animeUrl }, update: { $set: { title: title.slice(0, 200), image: typeof entry.image === 'string' ? entry.image : undefined, type: typeof entry.type === 'string' ? entry.type : undefined, rating: typeof entry.rating === 'string' || typeof entry.rating === 'number' ? String(entry.rating) : undefined, genres: Array.isArray(entry.genres) ? entry.genres.filter((genre): genre is string => typeof genre === 'string').slice(0, 50) : [] } }, upsert: true } };
  }).filter((operation): operation is NonNullable<typeof operation> => operation !== null);
  if (operations.length) await Anime.bulkWrite(operations, { ordered: false });
}
