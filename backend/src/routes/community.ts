import { Router } from 'express';
import { z } from 'zod';
import { requireAuth, requireAdmin } from '../middleware/auth';
import { Anime, AuditLog, Conversation, Message, Notification, RefreshSession, Report, User, UserBlock, WatchHistory } from '../models';

export const communityRouter = Router();
communityRouter.use(requireAuth);

communityRouter.get('/members', async (req, res, next) => {
  try {
    const q = z.string().trim().max(60).catch('').parse(req.query.q ?? '');
    const page = z.coerce.number().int().min(1).max(500).catch(1).parse(req.query.page);
    const filter = q ? { username: new RegExp(escapeRegex(q), 'i'), _id: { $ne: req.auth!.userId }, bannedAt: { $exists: false } } : { _id: { $ne: req.auth!.userId }, bannedAt: { $exists: false } };
    const users = await User.find(filter).select('username displayName avatar level verified').sort({ username: 1 }).skip((page - 1) * 20).limit(20).lean();
    res.json({ items: users, page, limit: 20 });
  } catch (error) { next(error); }
});

communityRouter.get('/conversations', async (req, res, next) => {
  try {
    const userId = req.auth!.userId;
    const blocks = await UserBlock.find({ $or: [{ userId }, { blockedUserId: userId }] }).select('userId blockedUserId').lean<Record<string, any>[]>();
    const blockedPeers = blocks.map((block) => String(block.userId) === userId ? String(block.blockedUserId) : String(block.userId));
    const items = await Conversation.find({ $and: [{ members: userId }, { members: { $nin: blockedPeers } }] }).sort({ updatedAt: -1 }).limit(100).populate('members', 'username displayName avatar level verified').lean();
    res.json({ items });
  } catch (error) { next(error); }
});

communityRouter.post('/conversations', async (req, res, next) => {
  try {
    const { memberId } = z.object({ memberId: z.string().regex(/^[a-f\d]{24}$/i) }).parse(req.body);
    const userId = req.auth!.userId;
    if (memberId === userId) { res.status(400).json({ error: 'Cannot start a conversation with yourself' }); return; }
    if (!await User.exists({ _id: memberId, bannedAt: { $exists: false } })) { res.status(404).json({ error: 'Member not found' }); return; }
    if (await UserBlock.exists({ $or: [{ userId, blockedUserId: memberId }, { userId: memberId, blockedUserId: userId }] })) { res.status(403).json({ error: 'Conversation unavailable because one member has blocked the other' }); return; }
    const members = [userId, memberId].sort();
    const conversationKey = members.join(':');
    const conversation = await Conversation.findOneAndUpdate({ conversationKey }, { $setOnInsert: { members, conversationKey } }, { upsert: true, new: true, setDefaultsOnInsert: true }).populate('members', 'username displayName avatar level verified');
    res.status(200).json({ conversation });
  } catch (error) { next(error); }
});

communityRouter.get('/messages', async (req, res, next) => {
  try {
    const conversationId = z.string().min(1).max(100).parse(req.query.conversationId ?? 'global');
    if (conversationId !== 'global' && !await canAccessPrivateConversation(req.auth!.userId, conversationId)) { res.status(403).json({ error: 'Conversation access denied or blocked' }); return; }
    const parsedBefore = req.query.before === undefined ? new Date() : new Date(String(req.query.before));
    if (Number.isNaN(parsedBefore.getTime())) { res.status(400).json({ error: 'Invalid message cursor' }); return; }
    const blockedIds = (await UserBlock.find({ userId: req.auth!.userId }).distinct('blockedUserId')).map(String);
    const filter: Record<string, unknown> = { conversationId, createdAt: { $lt: parsedBefore }, deletedAt: { $exists: false } };
    if (blockedIds.length) filter.senderId = { $nin: blockedIds };
    const items = await Message.find(filter).sort({ createdAt: -1 }).limit(50).populate('senderId', 'username displayName avatar level verified').lean();
    res.json({ items: items.reverse() });
  } catch (error) { next(error); }
});

communityRouter.post('/reports', async (req, res, next) => {
  try {
    const data = z.object({ targetId: z.string().regex(/^[a-f\d]{24}$/i), reason: z.string().trim().min(5).max(500) }).parse(req.body);
    if (!await Message.exists({ _id: data.targetId })) { res.status(404).json({ error: 'Message not found' }); return; }
    const report = await Report.create({ ...data, reporterId: req.auth!.userId });
    const moderators = await User.find({ role: { $in: ['admin', 'moderator'] }, bannedAt: { $exists: false } }).select('_id').lean();
    if (moderators.length) await Notification.insertMany(moderators.map((moderator) => ({ userId: moderator._id, type: 'message_report', content: `A chat message was reported: ${data.reason.slice(0, 120)}` })));
    res.status(201).json({ report });
  } catch (error) { next(error); }
});

communityRouter.delete('/messages/:id', async (req, res, next) => {
  try {
    const result = await Message.updateOne({ _id: req.params.id, senderId: req.auth!.userId, deletedAt: { $exists: false } }, { $set: { deletedAt: new Date(), content: 'Message deleted' }, $unset: { attachment: 1 } });
    if (!result.modifiedCount) { res.status(404).json({ error: 'Message not found or not yours' }); return; }
    res.status(204).end();
  } catch (error) { next(error); }
});

communityRouter.patch('/messages/:id/read', async (req, res, next) => {
  try {
    const message = await Message.findById(req.params.id).select('conversationId');
    if (!message) { res.status(404).json({ error: 'Message not found' }); return; }
    if (message.conversationId !== 'global' && !await canAccessPrivateConversation(req.auth!.userId, message.conversationId)) { res.status(403).json({ error: 'Conversation access denied or blocked' }); return; }
    await Message.updateOne({ _id: message._id }, { $addToSet: { readBy: req.auth!.userId } });
    res.status(204).end();
  } catch (error) { next(error); }
});

communityRouter.get('/blocks', async (req, res, next) => {
  try { const items = await UserBlock.find({ userId: req.auth!.userId }).sort({ createdAt: -1 }).populate('blockedUserId', 'username displayName avatar').lean(); res.json({ items }); }
  catch (error) { next(error); }
});
communityRouter.post('/blocks', async (req, res, next) => {
  try {
    const { userId: blockedUserId } = z.object({ userId: z.string().regex(/^[a-f\d]{24}$/i) }).parse(req.body);
    if (blockedUserId === req.auth!.userId) { res.status(400).json({ error: 'You cannot block yourself' }); return; }
    if (!await User.exists({ _id: blockedUserId })) { res.status(404).json({ error: 'Member not found' }); return; }
    await UserBlock.updateOne({ userId: req.auth!.userId, blockedUserId }, { $setOnInsert: { userId: req.auth!.userId, blockedUserId } }, { upsert: true });
    const conversations = await Conversation.find({ members: { $all: [req.auth!.userId, blockedUserId] } }).select('_id').lean();
    const io = req.app.get('io') as { in: (room: string) => { fetchSockets: () => Promise<Array<{ data: Record<string, unknown>; leave: (room: string) => Promise<void> }>> } } | undefined;
    if (io) for (const conversation of conversations) {
      const room = `conversation:${String(conversation._id)}`;
      const sockets = await io.in(room).fetchSockets();
      await Promise.all(sockets.filter((socket) => {
        const socketUser = socket.data.user as { id?: string } | undefined;
        return socketUser?.id === req.auth!.userId || socketUser?.id === blockedUserId;
      }).map((socket) => socket.leave(room)));
    }
    res.status(201).json({ blocked: true, userId: blockedUserId });
  } catch (error) { next(error); }
});
communityRouter.delete('/blocks/:userId', async (req, res, next) => {
  try { const userId = z.string().regex(/^[a-f\d]{24}$/i).parse(req.params.userId); await UserBlock.deleteOne({ userId: req.auth!.userId, blockedUserId: userId }); res.status(204).end(); }
  catch (error) { next(error); }
});

communityRouter.get('/notifications', async (req, res, next) => {
  try {
    const page = z.coerce.number().int().min(1).max(500).catch(1).parse(req.query.page);
    const limit = z.coerce.number().int().min(1).max(50).catch(20).parse(req.query.limit);
    const [items, total, unread] = await Promise.all([Notification.find({ userId: req.auth!.userId }).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit).lean(), Notification.countDocuments({ userId: req.auth!.userId }), Notification.countDocuments({ userId: req.auth!.userId, read: false })]);
    res.json({ items, total, unread, page, limit });
  } catch (error) { next(error); }
});
communityRouter.patch('/notifications/:id/read', async (req, res, next) => {
  try { const result = await Notification.updateOne({ _id: req.params.id, userId: req.auth!.userId }, { $set: { read: true } }); if (!result.matchedCount) { res.status(404).json({ error: 'Notification not found' }); return; } res.status(204).end(); }
  catch (error) { next(error); }
});
communityRouter.patch('/notifications/read-all', async (req, res, next) => {
  try { const result = await Notification.updateMany({ userId: req.auth!.userId, read: false }, { $set: { read: true } }); res.json({ modified: result.modifiedCount }); }
  catch (error) { next(error); }
});

async function canAccessPrivateConversation(userId: string, conversationId: string): Promise<boolean> {
  if (!/^[a-f\d]{24}$/i.test(conversationId)) return false;
  const conversation = await Conversation.findById(conversationId).select('members').lean<Record<string, any>>();
  if (!conversation || !conversation.members.some((member: unknown) => String(member) === userId)) return false;
  return !await UserBlock.exists({ $or: [{ userId, blockedUserId: { $in: conversation.members } }, { blockedUserId: userId, userId: { $in: conversation.members } }] });
}

export const adminRouter = Router();
adminRouter.use(requireAuth, requireAdmin);
adminRouter.get('/dashboard', async (_req, res, next) => {
  try {
    const since = new Date(Date.now() - 30 * 86400000);
    const [users, activeUsers, totalAnime, messages, watchActivity, openReports] = await Promise.all([User.countDocuments(), User.countDocuments({ lastSeenAt: { $gte: since } }), Anime.countDocuments(), Message.countDocuments(), WatchHistory.countDocuments({ watchedAt: { $gte: since } }), Report.countDocuments({ status: 'open' })]);
    res.json({ users, activeUsers, totalAnime, messages, watchActivity, openReports, database: 'connected', serverTime: new Date() });
  } catch (error) { next(error); }
});
adminRouter.get('/users', async (req, res, next) => {
  try {
    const page = z.coerce.number().int().min(1).max(500).catch(1).parse(req.query.page);
    const limit = z.coerce.number().int().min(1).max(50).catch(20).parse(req.query.limit);
    const q = z.string().trim().max(80).catch('').parse(req.query.q ?? '');
    const filter = q ? { $or: [{ username: new RegExp(escapeRegex(q), 'i') }, { email: new RegExp(escapeRegex(q), 'i') }] } : {};
    const [items, total] = await Promise.all([User.find(filter).select('username displayName email avatar role verified level xp createdAt bannedAt').skip((page - 1) * limit).limit(limit).lean(), User.countDocuments(filter)]);
    res.json({ items, total, page, limit });
  } catch (error) { next(error); }
});
adminRouter.patch('/users/:id', async (req, res, next) => {
  try {
    const data = z.object({ role: z.enum(['user', 'moderator', 'admin']).optional(), verified: z.enum(['none', 'member', 'creator', 'moderator', 'administrator']).optional(), banned: z.boolean().optional(), level: z.number().int().min(1).max(100).optional(), username: z.string().min(3).max(24).regex(/^[a-zA-Z0-9_]+$/).optional() }).refine((value) => Object.keys(value).length > 0).parse(req.body);
    if (String(req.params.id) === req.auth!.userId && (data.role === 'user' || data.banned === true)) { res.status(400).json({ error: 'You cannot demote or ban your own administrator account here' }); return; }
    const update: Record<string, unknown> = {};
    if (data.role) update.role = data.role;
    if (data.verified) update.verified = data.verified;
    if (data.username) update.username = data.username;
    if (data.level !== undefined) { update.level = data.level; update.xp = (data.level - 1) * 100; }
    if (data.banned !== undefined) update.bannedAt = data.banned ? new Date() : null;
    const user = await User.findByIdAndUpdate(req.params.id, update, { new: true, runValidators: true }).select('username displayName role verified level xp bannedAt');
    if (!user) { res.status(404).json({ error: 'Member not found' }); return; }
    if (data.banned === true) {
      await RefreshSession.deleteMany({ userId: user._id });
      const io = req.app.get('io') as { in: (room: string) => { disconnectSockets: (close: boolean) => void } } | undefined;
      io?.in(`user:${user.id}`).disconnectSockets(true);
    }
    await AuditLog.create({ actorId: req.auth!.userId, action: 'user.update', targetId: user._id, metadata: data });
    if (data.banned === true || data.role === 'user') await Notification.create({ userId: user._id, type: 'account_moderation', content: data.banned ? 'Your account was suspended by an administrator.' : 'Your account role was updated.' });
    res.json({ user });
  } catch (error) { next(error); }
});
adminRouter.get('/reports', async (req, res, next) => {
  try { const page = z.coerce.number().int().min(1).max(500).catch(1).parse(req.query.page); res.json({ items: await Report.find().sort({ createdAt: -1 }).skip((page - 1) * 30).limit(30).populate('reporterId', 'username').lean() }); }
  catch (error) { next(error); }
});
adminRouter.patch('/reports/:id', async (req, res, next) => {
  try { const { status } = z.object({ status: z.enum(['reviewed', 'dismissed']) }).parse(req.body); const report = await Report.findByIdAndUpdate(req.params.id, { status }, { new: true }); if (!report) { res.status(404).json({ error: 'Report not found' }); return; } await AuditLog.create({ actorId: req.auth!.userId, action: 'report.moderate', targetId: report._id, metadata: { status } }); res.json({ report }); }
  catch (error) { next(error); }
});
adminRouter.delete('/messages/:id', async (req, res, next) => {
  try { const message = await Message.findByIdAndUpdate(req.params.id, { $set: { content: 'Message removed by a moderator', deletedAt: new Date() }, $unset: { attachment: 1 } }, { new: true }); if (!message) { res.status(404).json({ error: 'Message not found' }); return; } await AuditLog.create({ actorId: req.auth!.userId, action: 'message.moderate.delete', targetId: message._id, metadata: { conversationId: message.conversationId } }); res.status(204).end(); }
  catch (error) { next(error); }
});
adminRouter.get('/audit-logs', async (req, res, next) => {
  try { const page = z.coerce.number().int().min(1).max(500).catch(1).parse(req.query.page); const items = await AuditLog.find().sort({ createdAt: -1 }).skip((page - 1) * 50).limit(50).populate('actorId', 'username').lean(); res.json({ items, page, limit: 50 }); }
  catch (error) { next(error); }
});

function escapeRegex(value: string): string { return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); }
