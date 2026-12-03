import { Router } from 'express';
import { z } from 'zod';
import { requireAuth } from '../middleware/auth';
import { EpisodeComment } from '../models';

export const commentsRouter = Router();

const httpsUrl = z.string().url().max(2048).refine((value) => value.startsWith('https://'), 'Only HTTPS URLs are allowed');

commentsRouter.get('/', async (req, res, next) => {
  try {
    const episodeUrl = httpsUrl.parse(req.query.episodeUrl);
    const page = z.coerce.number().int().min(1).max(1000).catch(1).parse(req.query.page);
    const filter = { episodeUrl, deletedAt: { $exists: false } };
    const [items, total] = await Promise.all([
      EpisodeComment.find(filter)
        .sort({ createdAt: -1 })
        .skip((page - 1) * 50)
        .limit(50)
        .populate('userId', 'username displayName avatar level verified')
        .lean(),
      EpisodeComment.countDocuments(filter),
    ]);
    res.json({ items, total, page, limit: 50 });
  } catch (error) { next(error); }
});

commentsRouter.post('/', requireAuth, async (req, res, next) => {
  try {
    const input = z.object({
      animeUrl: httpsUrl,
      episodeUrl: httpsUrl,
      content: z.string().trim().min(1).max(1000),
    }).parse(req.body);
    const comment = await EpisodeComment.create({ ...input, userId: req.auth!.userId });
    const populated = await comment.populate('userId', 'username displayName avatar level verified');
    res.status(201).json({ comment: populated });
  } catch (error) { next(error); }
});

commentsRouter.delete('/:id', requireAuth, async (req, res, next) => {
  try {
    const comment = await EpisodeComment.findById(req.params.id);
    if (!comment || comment.deletedAt) { res.status(404).json({ error: 'Comment not found' }); return; }
    if (String(comment.userId) !== req.auth!.userId && req.auth!.role !== 'admin') {
      res.status(403).json({ error: 'You can only delete your own comment' });
      return;
    }
    comment.deletedAt = new Date();
    comment.content = '[deleted]';
    await comment.save();
    res.status(204).end();
  } catch (error) { next(error); }
});
