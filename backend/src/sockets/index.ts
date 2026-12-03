import type { Server } from 'socket.io';
import { Conversation, Message, User } from '../models';
import { verifyAccess } from '../utils/tokens';

export function configureSockets(io: Server): void {
  io.use(async (socket, next) => {
    try { const token = socket.handshake.auth?.token; if (typeof token !== 'string') return next(new Error('Authentication required')); const claims = verifyAccess(token); const user = await User.findById(claims.sub).select('_id role username bannedAt').lean<Record<string, any>>(); if (!user || user.bannedAt) return next(new Error('Account is not allowed')); socket.data.user = { id: String(user._id), username: user.username, role: user.role }; next(); } catch { next(new Error('Invalid access token')); }
  });
  io.on('connection', (socket) => {
    const user = socket.data.user as { id: string; username: string; role: string };
    socket.join('conversation:global');
    socket.on('conversation:join', async (conversationId: unknown, ack?: (data: unknown) => void) => {
      if (typeof conversationId !== 'string' || conversationId.length > 100) return ack?.({ error: 'Invalid conversation' });
      if (conversationId !== 'global' && !await Conversation.exists({ _id: conversationId, members: user.id })) return ack?.({ error: 'Conversation access denied' });
      socket.join(`conversation:${conversationId}`); ack?.({ ok: true });
    });
    socket.on('message:send', async (payload: unknown, ack?: (data: unknown) => void) => {
      try {
        if (!payload || typeof payload !== 'object') return ack?.({ error: 'Invalid message' });
        const { conversationId, content } = payload as Record<string, unknown>;
        if (typeof conversationId !== 'string' || conversationId.length > 100 || typeof content !== 'string') return ack?.({ error: 'Invalid message' });
        const clean = content.replace(/<[^>]*>/g, '').replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, '').trim();
        if (!clean || clean.length > 1000) return ack?.({ error: 'Message must be between 1 and 1000 characters' });
        if (conversationId !== 'global' && !await Conversation.exists({ _id: conversationId, members: user.id })) return ack?.({ error: 'Conversation access denied' });
        const recent = await Message.countDocuments({ senderId: user.id, createdAt: { $gte: new Date(Date.now() - 10_000) } });
        if (recent >= 8) return ack?.({ error: 'Message rate limit exceeded' });
        const message = await Message.create({ conversationId, senderId: user.id, content: clean, readBy: [user.id] });
        const populated = await message.populate('senderId', 'username displayName avatar level verified');
        io.to(`conversation:${conversationId}`).emit('message:new', populated);
        if (conversationId !== 'global') await Conversation.findByIdAndUpdate(conversationId, { lastMessage: clean.slice(0, 120), updatedAt: new Date() });
        ack?.({ ok: true, id: message.id });
      } catch { ack?.({ error: 'Message could not be sent' }); }
    });
    socket.on('message:read', async (payload: unknown) => { if (!payload || typeof payload !== 'object') return; const { messageId } = payload as Record<string, unknown>; if (typeof messageId !== 'string') return; const message = await Message.findById(messageId).select('conversationId'); if (!message) return; if (message.conversationId !== 'global' && !await Conversation.exists({ _id: message.conversationId, members: user.id })) return; await Message.updateOne({ _id: messageId }, { $addToSet: { readBy: user.id } }); io.to(`conversation:${message.conversationId}`).emit('message:read', { messageId, userId: user.id }); });
    socket.on('typing', async (payload: unknown) => { if (!payload || typeof payload !== 'object') return; const id = (payload as Record<string, unknown>).conversationId; if (typeof id !== 'string' || id.length > 100) return; if (id !== 'global' && !await Conversation.exists({ _id: id, members: user.id })) return; socket.to(`conversation:${id}`).emit('typing', { userId: user.id, username: user.username }); });
    socket.on('disconnect', () => { io.emit('member:offline', { userId: user.id }); });
  });
}
