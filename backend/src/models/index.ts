import { Schema, model, models, Types } from 'mongoose';

const userSchema = new Schema({
  googleId: { type: String, unique: true, sparse: true, index: true }, email: { type: String, required: true, unique: true, lowercase: true },
  username: { type: String, required: true, unique: true, minlength: 3, maxlength: 24, match: /^[a-zA-Z0-9_]+$/ },
  displayName: { type: String, required: true, maxlength: 80 }, avatar: String, cover: String, bio: { type: String, maxlength: 300, default: '' },
  role: { type: String, enum: ['user', 'moderator', 'admin'], default: 'user' }, verified: { type: String, enum: ['none', 'member', 'creator', 'moderator', 'administrator'], default: 'none' },
  level: { type: Number, default: 1, min: 1 }, xp: { type: Number, default: 0, min: 0 }, watchTime: { type: Number, default: 0 }, lastSeenAt: Date, bannedAt: Date
}, { timestamps: true });
const refreshSchema = new Schema({ userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true }, sessionId: { type: String, required: true, index: true }, tokenHash: { type: String, required: true, unique: true }, expiresAt: { type: Date, required: true, expires: 0 } }, { timestamps: true });
const animeSchema = new Schema({ animeUrl: { type: String, required: true, unique: true }, title: { type: String, required: true }, image: String, type: String, rating: String, genres: [String] }, { timestamps: true });
const historySchema = new Schema({ userId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, animeUrl: { type: String, required: true }, animeTitle: String, image: String, episodeUrl: { type: String, required: true }, episodeTitle: String, progress: { type: Number, min: 0, max: 1, default: 0 }, duration: { type: Number, min: 0, default: 0 }, watchedAt: { type: Date, default: Date.now }, xpAwarded: { type: Boolean, default: false } }, { timestamps: true });
historySchema.index({ userId: 1, episodeUrl: 1 }, { unique: true }); historySchema.index({ userId: 1, watchedAt: -1 });
const favoriteSchema = new Schema({ userId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, animeUrl: { type: String, required: true }, title: String, image: String }, { timestamps: true }); favoriteSchema.index({ userId: 1, animeUrl: 1 }, { unique: true });
const attachmentSchema = new Schema({ mimeType: { type: String, enum: ['image/jpeg', 'image/png', 'image/webp'], required: true }, base64: { type: String, required: true, maxlength: 700000 } }, { _id: false });
const messageSchema = new Schema({ conversationId: { type: String, required: true, index: true }, senderId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, content: { type: String, default: '', maxlength: 1000 }, messageType: { type: String, enum: ['text', 'image'], default: 'text' }, attachment: { type: attachmentSchema, required: false }, readBy: [{ type: Schema.Types.ObjectId, ref: 'User' }], deletedAt: Date }, { timestamps: true }); messageSchema.index({ conversationId: 1, createdAt: -1 });
const episodeCommentSchema = new Schema({ animeUrl: { type: String, required: true, maxlength: 2048 }, episodeUrl: { type: String, required: true, maxlength: 2048 }, userId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, content: { type: String, required: true, trim: true, minlength: 1, maxlength: 1000 }, deletedAt: Date }, { timestamps: true }); episodeCommentSchema.index({ episodeUrl: 1, createdAt: -1 });
const conversationSchema = new Schema({ members: [{ type: Schema.Types.ObjectId, ref: 'User', required: true }], conversationKey: { type: String, unique: true, sparse: true }, lastMessage: String, updatedAt: { type: Date, default: Date.now } }, { timestamps: true }); conversationSchema.index({ members: 1, updatedAt: -1 });
const blockSchema = new Schema({ userId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, blockedUserId: { type: Schema.Types.ObjectId, ref: 'User', required: true } }, { timestamps: true }); blockSchema.index({ userId: 1, blockedUserId: 1 }, { unique: true }); blockSchema.index({ blockedUserId: 1, userId: 1 });
const notificationSchema = new Schema({ userId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, type: { type: String, required: true, maxlength: 60 }, content: { type: String, required: true, maxlength: 500 }, read: { type: Boolean, default: false } }, { timestamps: true }); notificationSchema.index({ userId: 1, read: 1, createdAt: -1 });
const xpEventSchema = new Schema({ userId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, eventId: { type: Schema.Types.ObjectId, required: true }, amount: { type: Number, required: true }, reason: { type: String, required: true, maxlength: 80 } }, { timestamps: true }); xpEventSchema.index({ userId: 1, eventId: 1 }, { unique: true });
const reportSchema = new Schema({ reporterId: { type: Schema.Types.ObjectId, ref: 'User', required: true }, targetId: { type: Schema.Types.ObjectId, required: true }, reason: { type: String, required: true, maxlength: 500 }, status: { type: String, enum: ['open', 'reviewed', 'dismissed'], default: 'open' } }, { timestamps: true });
const auditSchema = new Schema({ actorId: { type: Schema.Types.ObjectId, ref: 'User' }, action: { type: String, required: true }, targetId: Types.ObjectId, metadata: Schema.Types.Mixed }, { timestamps: true });

export const User = models.User || model('User', userSchema);
export const RefreshSession = models.RefreshSession || model('RefreshSession', refreshSchema);
export const Anime = models.Anime || model('Anime', animeSchema);
export const WatchHistory = models.WatchHistory || model('WatchHistory', historySchema);
export const Favorite = models.Favorite || model('Favorite', favoriteSchema);
export const Message = models.Message || model('Message', messageSchema);
export const EpisodeComment = models.EpisodeComment || model('EpisodeComment', episodeCommentSchema);
export const Conversation = models.Conversation || model('Conversation', conversationSchema);
export const UserBlock = models.UserBlock || model('UserBlock', blockSchema);
export const Notification = models.Notification || model('Notification', notificationSchema);
export const XpEvent = models.XpEvent || model('XpEvent', xpEventSchema);
export const Report = models.Report || model('Report', reportSchema);
export const AuditLog = models.AuditLog || model('AuditLog', auditSchema);
