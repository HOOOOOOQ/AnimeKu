import crypto from 'node:crypto';
import jwt from 'jsonwebtoken';
import { env } from '../config/env';

export function accessToken(userId: string, role: string, sessionId: string): string {
  return jwt.sign({ sub: userId, role, sid: sessionId }, env.JWT_ACCESS_SECRET, { expiresIn: '15m', issuer: 'animeku-api', audience: 'animeku-client' });
}
export function newRefreshToken(): string { return crypto.randomBytes(48).toString('base64url'); }
export function hashToken(token: string): string { return crypto.createHash('sha256').update(token).digest('hex'); }
export function verifyAccess(token: string): { sub: string; role: string; sid: string } {
  return jwt.verify(token, env.JWT_ACCESS_SECRET, { issuer: 'animeku-api', audience: 'animeku-client' }) as { sub: string; role: string; sid: string };
}
