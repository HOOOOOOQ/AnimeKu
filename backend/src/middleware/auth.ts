import type { NextFunction, Request, Response } from 'express';
import { User } from '../models';
import { verifyAccess } from '../utils/tokens';

declare global { namespace Express { interface Request { auth?: { userId: string; role: string } } } }
export async function requireAuth(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const raw = req.header('authorization');
    if (!raw?.startsWith('Bearer ')) { res.status(401).json({ error: 'Authentication required' }); return; }
    const claims = verifyAccess(raw.slice(7));
    const user = await User.findById(claims.sub).select('_id role bannedAt').lean<Record<string, any>>();
    if (!user || user.bannedAt) { res.status(401).json({ error: 'Session is not valid' }); return; }
    req.auth = { userId: String(user._id), role: user.role };
    void User.updateOne({ _id: user._id, $or: [{ lastSeenAt: { $exists: false } }, { lastSeenAt: { $lt: new Date(Date.now() - 60_000) } }] }, { $set: { lastSeenAt: new Date() } });
    next();
  } catch { res.status(401).json({ error: 'Invalid or expired access token' }); }
}
export function requireAdmin(req: Request, res: Response, next: NextFunction): void {
  if (req.auth?.role !== 'admin') { res.status(403).json({ error: 'Administrator access required' }); return; }
  next();
}
