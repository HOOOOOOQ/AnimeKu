import type { NextFunction, Request, Response } from 'express';
import { RefreshSession, User } from '../models';
import { verifyAccess } from '../utils/tokens';

declare global { namespace Express { interface Request { auth?: { userId: string; role: string; sessionId: string } } } }
export async function requireAuth(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const raw = req.header('authorization');
    if (!raw?.startsWith('Bearer ')) { res.status(401).json({ error: 'Authentication required' }); return; }
    const claims = verifyAccess(raw.slice(7));
    if (typeof claims.sid !== 'string' || !claims.sid) { res.status(401).json({ error: 'Session is not valid' }); return; }
    const [user, activeSession] = await Promise.all([User.findById(claims.sub).select('_id role bannedAt').lean<Record<string, any>>(), RefreshSession.exists({ userId: claims.sub, sessionId: claims.sid, expiresAt: { $gt: new Date() } })]);
    if (!user || user.bannedAt || !activeSession) { res.status(401).json({ error: 'Session is not valid' }); return; }
    req.auth = { userId: String(user._id), role: user.role, sessionId: claims.sid };
    void User.updateOne({ _id: user._id, $or: [{ lastSeenAt: { $exists: false } }, { lastSeenAt: { $lt: new Date(Date.now() - 60_000) } }] }, { $set: { lastSeenAt: new Date() } }).catch((error: unknown) => console.error('Could not update member activity:', error));
    next();
  } catch { res.status(401).json({ error: 'Invalid or expired access token' }); }
}
export function requireAdmin(req: Request, res: Response, next: NextFunction): void {
  if (req.auth?.role !== 'admin') { res.status(403).json({ error: 'Administrator access required' }); return; }
  next();
}
