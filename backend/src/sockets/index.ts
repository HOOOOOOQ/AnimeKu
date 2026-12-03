import type { Server, Socket } from 'socket.io';
import { Conversation, Message, Notification, RefreshSession, User, UserBlock } from '../models';
import { verifyAccess } from '../utils/tokens';

type ChatUser = { id: string; username: string; role: string; sessionId: string };
type Ack = (result: { ok?: boolean; id?: string; error?: string }) => void;
const activeConnections = new Map<string, number>();
const activeUserFilter = (id: string) => ({ _id: id, $or: [{ bannedAt: { $exists: false } }, { bannedAt: null }] });

export function configureSockets(io: Server): void {
  io.use(async (socket, next) => {
    try {
      const token = socket.handshake.auth?.token;
      if (typeof token !== 'string') return next(new Error('Authentication required'));
      const claims = verifyAccess(token);
      if (typeof claims.sid !== 'string' || !claims.sid) return next(new Error('Session is not valid'));
      const [user, session] = await Promise.all([User.findById(claims.sub).select('_id role username bannedAt').lean<Record<string, unknown>>(), RefreshSession.exists({ userId: claims.sub, sessionId: claims.sid, expiresAt: { $gt: new Date() } })]);
      if (!user || user.bannedAt || !session) return next(new Error('Account is not allowed'));
      socket.data.user = { id: String(user._id), username: String(user.username), role: String(user.role), sessionId: claims.sid } satisfies ChatUser;
      next();
    } catch (error) {
      console.warn('Socket authentication failed:', error instanceof Error ? error.message : 'unknown error');
      next(new Error('Invalid access token'));
    }
  });

  io.on('connection', (socket) => {
    const user = socket.data.user as ChatUser;
    socket.join('conversation:global');
    socket.join(`user:${user.id}`);
    socket.join(`session:${user.sessionId}`);
    socket.join('presence');
    const previous = activeConnections.get(user.id) ?? 0;
    activeConnections.set(user.id, previous + 1);
    if (previous === 0) io.to('presence').emit('member:online', { userId: user.id, username: user.username });

    socket.on('conversation:join', (conversationId: unknown, ack?: Ack) => {
      void (async () => {
        if (typeof conversationId !== 'string' || conversationId.length > 100) return ack?.({ error: 'Invalid conversation' });
        if (!await canAccessConversation(user.id, conversationId)) return ack?.({ error: 'Conversation access denied' });
        const previousConversation = socket.data.activeConversation as string | undefined;
        if (previousConversation && previousConversation !== 'global' && previousConversation !== conversationId) socket.leave(`conversation:${previousConversation}`);
        socket.data.activeConversation = conversationId;
        socket.join(`conversation:${conversationId}`);
        ack?.({ ok: true });
      })().catch((error: unknown) => { console.error('Socket join failed:', error); ack?.({ error: 'Unable to join conversation' }); });
    });

    socket.on('message:send', (payload: unknown, ack?: Ack) => {
      void sendMessage(io, socket, user, payload, ack).catch((error: unknown) => { console.error('Socket message failed:', error); ack?.({ error: 'Message could not be sent' }); });
    });

    socket.on('message:read', (payload: unknown) => {
      void markRead(io, user, payload).catch((error: unknown) => console.error('Socket read receipt failed:', error));
    });

    socket.on('typing', (payload: unknown) => {
      void sendTyping(socket, user, payload).catch((error: unknown) => console.error('Socket typing event failed:', error));
    });

    socket.on('disconnect', () => {
      const remaining = (activeConnections.get(user.id) ?? 1) - 1;
      if (remaining <= 0) { activeConnections.delete(user.id); io.to('presence').emit('member:offline', { userId: user.id }); }
      else activeConnections.set(user.id, remaining);
    });
  });
}

async function sendMessage(io: Server, socket: Socket, user: ChatUser, payload: unknown, ack?: Ack): Promise<void> {
  if (!payload || typeof payload !== 'object') { ack?.({ error: 'Invalid message' }); return; }
  const body = payload as Record<string, unknown>;
  const { conversationId, content, imageDataUrl } = body;
  if (typeof conversationId !== 'string' || conversationId.length > 100 || typeof content !== 'string') { ack?.({ error: 'Invalid message' }); return; }
  const clean = sanitizeText(content);
  const attachment = imageDataUrl === undefined ? undefined : decodeSafeImage(imageDataUrl);
  if (imageDataUrl !== undefined && !attachment) { ack?.({ error: 'Image must be a valid JPEG, PNG, or WebP under 512 KiB' }); return; }
  if (!clean && !attachment) { ack?.({ error: 'Message cannot be empty' }); return; }
  if (clean.length > 500) { ack?.({ error: 'Message text cannot exceed 500 characters' }); return; }
  if (!await User.exists(activeUserFilter(user.id))) { socket.disconnect(true); ack?.({ error: 'Account is suspended' }); return; }
  if (!await canAccessConversation(user.id, conversationId)) { ack?.({ error: 'Conversation access denied' }); return; }
  const recent = await Message.countDocuments({ senderId: user.id, createdAt: { $gte: new Date(Date.now() - 10_000) } });
  if (recent >= 8) { ack?.({ error: 'Message rate limit exceeded' }); return; }
  const message = await Message.create({ conversationId, senderId: user.id, content: clean, messageType: attachment ? 'image' : 'text', attachment, readBy: [user.id] });
  const populated = await message.populate('senderId', 'username displayName avatar level verified');
  io.to(`conversation:${conversationId}`).emit('message:new', populated);
  if (conversationId !== 'global') {
    await Conversation.findByIdAndUpdate(conversationId, { lastMessage: attachment ? 'Image' : clean.slice(0, 120), updatedAt: new Date() });
    const conversation = await Conversation.findById(conversationId).select('members').lean<Record<string, any>>();
    const recipients: string[] = (conversation?.members ?? []).map((id: unknown) => String(id)).filter((id: string) => id !== user.id);
    if (recipients.length) await Notification.insertMany(recipients.map((userId: string) => ({ userId, type: 'private_message', content: `New message from ${user.username}` })));
  }
  ack?.({ ok: true, id: message.id });
}

async function canAccessConversation(userId: string, conversationId: string): Promise<boolean> {
  if (conversationId === 'global') return true;
  if (!/^[a-f\d]{24}$/i.test(conversationId)) return false;
  const conversation = await Conversation.findById(conversationId).select('members').lean<Record<string, any>>();
  if (!conversation || !conversation.members.some((member: unknown) => String(member) === userId)) return false;
  return !await UserBlock.exists({ $or: [{ userId, blockedUserId: { $in: conversation.members } }, { blockedUserId: userId, userId: { $in: conversation.members } }] });
}

async function markRead(io: Server, user: ChatUser, payload: unknown): Promise<void> {
  if (!payload || typeof payload !== 'object') return;
  const messageId = (payload as Record<string, unknown>).messageId;
  if (typeof messageId !== 'string' || !/^[a-f\d]{24}$/i.test(messageId)) return;
  const message = await Message.findById(messageId).select('conversationId senderId');
  if (!message || String(message.senderId) === user.id || !await canAccessConversation(user.id, message.conversationId)) return;
  await Message.updateOne({ _id: messageId }, { $addToSet: { readBy: user.id } });
  io.to(`conversation:${message.conversationId}`).emit('message:read', { messageId, userId: user.id });
}

async function sendTyping(socket: Socket, user: ChatUser, payload: unknown): Promise<void> {
  if (!payload || typeof payload !== 'object') return;
  const conversationId = (payload as Record<string, unknown>).conversationId;
  if (typeof conversationId !== 'string' || conversationId.length > 100 || !await canAccessConversation(user.id, conversationId)) return;
  socket.to(`conversation:${conversationId}`).emit('typing', { userId: user.id, username: user.username });
}

function sanitizeText(content: string): string { return content.replace(/<[^>]*>/g, '').replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, '').trim(); }
function decodeSafeImage(value: unknown): { mimeType: 'image/jpeg' | 'image/png' | 'image/webp'; base64: string } | undefined {
  if (typeof value !== 'string') return undefined;
  const match = /^data:(image\/(?:jpeg|png|webp));base64,([A-Za-z0-9+/]+={0,2})$/.exec(value);
  if (!match || match[2].length > 700000) return undefined;
  const mimeType = match[1] as 'image/jpeg' | 'image/png' | 'image/webp';
  const bytes = Buffer.from(match[2], 'base64');
  if (bytes.length === 0 || bytes.length > 512 * 1024 || bytes.toString('base64') !== match[2]) return undefined;
  const valid = mimeType === 'image/jpeg' ? bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff
    : mimeType === 'image/png' ? bytes.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]))
      : bytes.toString('ascii', 0, 4) === 'RIFF' && bytes.toString('ascii', 8, 12) === 'WEBP';
  return valid ? { mimeType, base64: match[2] } : undefined;
}
