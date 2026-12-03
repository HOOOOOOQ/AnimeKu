import { Router } from 'express';
import mongoose from 'mongoose';
import { z } from 'zod';
import { requireAuth } from '../middleware/auth';
import { Anime, AuditLog, Favorite, User, WatchHistory, XpEvent } from '../models';
import { titleForLevel } from '../utils/title';
import { qualifiesForEpisodeXp, XP_PER_EPISODE } from '../utils/watch-reward';

export const memberRouter = Router();
memberRouter.use(requireAuth);
const watchSchema = z.object({ animeUrl: z.string().url().max(1000), animeTitle: z.string().max(200).optional(), image: z.string().url().optional(), episodeUrl: z.string().url().max(1000), episodeTitle: z.string().max(200).optional(), progress: z.number().min(0).max(1), duration: z.number().int().min(0).max(86400) });
memberRouter.post('/watch', async (req, res, next) => {
  try {
    const data = watchSchema.parse(req.body);
    const userId = req.auth!.userId;
    const record = await WatchHistory.findOneAndUpdate({ userId, episodeUrl: data.episodeUrl }, { $set: { ...data, watchedAt: new Date() } }, { upsert: true, new: true, setDefaultsOnInsert: true });
    let levelUp: { level: number; title: string } | undefined;
    if (qualifiesForEpisodeXp(data.progress, data.duration)) {
      const session = await mongoose.startSession();
      try {
        await session.withTransaction(async () => {
          const claim = await WatchHistory.updateOne({ _id: record._id, xpAwarded: false }, { $set: { xpAwarded: true } }, { session });
          if (claim.modifiedCount !== 1) return;
          await XpEvent.create([{ userId, eventId: record._id, amount: XP_PER_EPISODE, reason: 'episode_completion' }], { session });
          const user = await User.findOneAndUpdate({ _id: userId }, { $inc: { xp: XP_PER_EPISODE, watchTime: Math.floor(data.duration * data.progress) } }, { new: true, session });
          if (!user) throw new Error('Cannot award XP: account no longer exists');
          const nextLevel = Math.min(100, Math.floor(user.xp / 100) + 1);
          if (nextLevel > user.level) { await User.updateOne({ _id: userId }, { $set: { level: nextLevel } }, { session }); levelUp = { level: nextLevel, title: titleForLevel(nextLevel) }; }
        });
      } finally { await session.endSession(); }
      record.xpAwarded = true;
    }
    res.json({ history: record, levelUp });
  } catch (error) { next(error); }
});
memberRouter.get('/history', async (req, res, next) => {
  try { const page = Math.max(1, Math.min(500, Number(req.query.page) || 1)); const limit = Math.min(50, Math.max(1, Number(req.query.limit) || 20)); const [items, total] = await Promise.all([WatchHistory.find({ userId: req.auth!.userId }).sort({ watchedAt: -1 }).skip((page - 1) * limit).limit(limit).lean(), WatchHistory.countDocuments({ userId: req.auth!.userId })]); res.json({ items, page, limit, total }); } catch (error) { next(error); }
});
memberRouter.get('/xp-history', async (req, res, next) => { try { const page = Math.max(1, Math.min(500, Number(req.query.page) || 1)); const limit = Math.min(50, Math.max(1, Number(req.query.limit) || 20)); const items = await XpEvent.find({ userId: req.auth!.userId }).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit).lean(); res.json({ items, page, limit }); } catch (error) { next(error); } });
memberRouter.get('/recommendations', async (req, res, next) => {
  try {
    const [history, favorites] = await Promise.all([WatchHistory.find({ userId: req.auth!.userId }).sort({ watchedAt: -1 }).limit(30).select('animeUrl').lean(), Favorite.find({ userId: req.auth!.userId }).select('animeUrl').lean()]);
    const excluded = [...new Set([...history.map((item) => item.animeUrl), ...favorites.map((item) => item.animeUrl)])];
    const watched = await Anime.find({ animeUrl: { $in: excluded.slice(0, 30) } }).select('genres').lean();
    const genres = [...new Set(watched.flatMap((item) => item.genres ?? []))].slice(0, 20);
    if (!genres.length) { res.json({ items: [], reason: 'Watch a few series to personalize recommendations.' }); return; }
    const items = await Anime.find({ animeUrl: { $nin: excluded }, genres: { $in: genres } }).sort({ updatedAt: -1 }).limit(20).lean();
    res.json({ items, basedOn: genres });
  } catch (error) { next(error); }
});
memberRouter.get('/favorites', async (req, res, next) => { try { res.json({ items: await Favorite.find({ userId: req.auth!.userId }).sort({ createdAt: -1 }).lean() }); } catch (error) { next(error); } });
memberRouter.put('/favorites', async (req, res, next) => {
  try { const data = z.object({ animeUrl: z.string().url().max(1000), title: z.string().max(200), image: z.string().url().optional() }).parse(req.body); const item = await Favorite.findOneAndUpdate({ userId: req.auth!.userId, animeUrl: data.animeUrl }, { $set: data }, { upsert: true, new: true }); res.json({ item }); } catch (error) { next(error); }
});
memberRouter.delete('/favorites', async (req, res, next) => { try { const animeUrl = z.string().url().parse(req.query.animeUrl); await Favorite.deleteOne({ userId: req.auth!.userId, animeUrl }); res.status(204).end(); } catch (error) { next(error); } });
memberRouter.put('/profile', async (req, res, next) => {
  try {
    const httpsUrl = z.string().url().refine((value) => value.startsWith('https://'), 'Only HTTPS image URLs are accepted').nullable().optional();
    const data = z.object({ username: z.string().trim().min(3).max(24).regex(/^[a-zA-Z0-9_]+$/).optional(), displayName: z.string().trim().min(1).max(80).optional(), bio: z.string().trim().max(300).optional(), avatar: httpsUrl, cover: httpsUrl }).strict().refine((value) => Object.keys(value).length > 0).parse(req.body);
    const user = await User.findByIdAndUpdate(req.auth!.userId, { $set: data }, { new: true, runValidators: true }).select('-googleId -__v');
    if (!user) { res.status(404).json({ error: 'Member not found' }); return; }
    await AuditLog.create({ actorId: user._id, action: 'profile.update', targetId: user._id, metadata: { fields: Object.keys(data) } });
    res.json({ user });
  } catch (error) { next(error); }
});
memberRouter.get('/profile', async (req, res, next) => {
  try { const user = await User.findById(req.auth!.userId).select('username displayName avatar cover bio role level xp verified createdAt watchTime'); if (!user) { res.status(404).json({ error: 'Member not found' }); return; } const [animeCount, episodeCount] = await Promise.all([WatchHistory.distinct('animeUrl', { userId: user._id }), WatchHistory.countDocuments({ userId: user._id })]); res.json({ user: { ...user.toObject(), title: titleForLevel(user.level), totalAnimeWatched: animeCount.length, totalEpisodesWatched: episodeCount } }); } catch (error) { next(error); }
});
memberRouter.get('/profile/:username', async (req, res, next) => { try { const user = await User.findOne({ username: req.params.username }).select('username displayName avatar cover bio level xp verified createdAt'); if (!user) { res.status(404).json({ error: 'Member not found' }); return; } const [totalAnimeWatched, totalEpisodesWatched] = await Promise.all([WatchHistory.distinct('animeUrl', { userId: user._id }), WatchHistory.countDocuments({ userId: user._id })]); res.json({ user: { ...user.toObject(), title: titleForLevel(user.level), totalAnimeWatched: totalAnimeWatched.length, totalEpisodesWatched } }); } catch (error) { next(error); }
});
