import { Router } from 'express';
import { OAuth2Client } from 'google-auth-library';
import { z } from 'zod';
import { env } from '../config/env';
import { RefreshSession, User } from '../models';
import { requireAuth } from '../middleware/auth';
import { accessToken, hashToken, newRefreshToken } from '../utils/tokens';

export const authRouter = Router();
const googleClient = new OAuth2Client(env.GOOGLE_CLIENT_ID);
const googleSchema = z.object({ idToken: z.string().min(20) });
const refreshSchema = z.object({ refreshToken: z.string().min(32) });
const usernameFrom = (name: string, suffix: string) => `${name.normalize('NFKD').replace(/[^a-zA-Z0-9]/g, '').slice(0, 14) || 'animeku'}_${suffix.slice(-6)}`;

async function issueSession(userId: string, role: string, sessionId = newRefreshToken()) {
  const refreshToken = newRefreshToken();
  await RefreshSession.create({ userId, sessionId, tokenHash: hashToken(refreshToken), expiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000) });
  return { accessToken: accessToken(userId, role, sessionId), refreshToken, expiresIn: 900 };
}
authRouter.post('/google', async (req, res, next) => {
  try {
    const input = googleSchema.parse(req.body);
    const ticket = await googleClient.verifyIdToken({ idToken: input.idToken, audience: env.GOOGLE_CLIENT_ID });
    const claims = ticket.getPayload();
    if (!claims?.sub || !claims.email || !claims.email_verified) { res.status(401).json({ error: 'Google account email must be verified' }); return; }
    let user = await User.findOne({ googleId: claims.sub });
    if (!user) {
      user = await User.findOne({ email: claims.email.toLowerCase() });
      if (user) { user.googleId = claims.sub; await user.save(); }
      else user = await User.create({ googleId: claims.sub, email: claims.email, username: usernameFrom(claims.name ?? '', claims.sub), displayName: claims.name ?? 'Animeku Member', avatar: claims.picture });
    }
    if (user.bannedAt) { res.status(403).json({ error: 'This account is suspended' }); return; }
    res.json({ user: { id: user.id, email: user.email, username: user.username, displayName: user.displayName, avatar: user.avatar }, ...await issueSession(user.id, user.role) });
  } catch (error) { next(error); }
});
authRouter.post('/refresh', async (req, res, next) => {
  try {
    const { refreshToken } = refreshSchema.parse(req.body);
    const hash = hashToken(refreshToken);
    const session = await RefreshSession.findOneAndDelete({ tokenHash: hash, expiresAt: { $gt: new Date() } });
    if (!session) { res.status(401).json({ error: 'Refresh token expired or already used' }); return; }
    const user = await User.findById(session.userId);
    if (!user || user.bannedAt) { res.status(401).json({ error: 'Session is not valid' }); return; }
    // Legacy refresh records created before session identifiers were added get a new session id on rotation.
    const sessionId = typeof session.sessionId === 'string' && session.sessionId ? session.sessionId : newRefreshToken();
    res.json({ ...await issueSession(user.id, user.role, sessionId), user: { id: user.id, email: user.email, username: user.username, displayName: user.displayName, avatar: user.avatar } });
  } catch (error) { next(error); }
});
authRouter.post('/logout', async (req, res, next) => {
  try {
    const parsed = refreshSchema.safeParse(req.body);
    if (parsed.success) {
      const session = await RefreshSession.findOneAndDelete({ tokenHash: hashToken(parsed.data.refreshToken) });
      if (session) {
        await RefreshSession.deleteMany({ sessionId: session.sessionId });
        const io = req.app.get('io') as { in: (room: string) => { disconnectSockets: (close: boolean) => void } } | undefined;
        io?.in(`session:${session.sessionId}`).disconnectSockets(true);
      }
    }
    res.status(204).end();
  } catch (error) { next(error); }
});
authRouter.get('/me', requireAuth, async (req, res, next) => {
  try { const user = await User.findById(req.auth!.userId).select('-googleId -__v'); res.json({ user }); } catch (error) { next(error); }
});
