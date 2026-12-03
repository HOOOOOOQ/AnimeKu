import { beforeAll, describe, expect, it } from 'vitest';

process.env.MONGODB_URI = 'mongodb://127.0.0.1:27017/animeku-test';
process.env.JWT_ACCESS_SECRET = 'test-access-secret-with-more-than-thirty-two-characters';
process.env.JWT_REFRESH_SECRET = 'test-refresh-secret-with-more-than-thirty-two-characters';
process.env.GOOGLE_CLIENT_ID = 'test-client.apps.googleusercontent.com';

let tokens: typeof import('../src/utils/tokens');
beforeAll(async () => { tokens = await import('../src/utils/tokens'); });

describe('session-bound auth tokens', () => {
  it('embeds the session id in a verifiable short-lived access token', () => {
    const token = tokens.accessToken('member-id', 'user', 'session-id');
    expect(tokens.verifyAccess(token)).toMatchObject({ sub: 'member-id', role: 'user', sid: 'session-id' });
  });

  it('generates unpredictable refresh tokens and stores only a one-way hash', () => {
    const first = tokens.newRefreshToken();
    const second = tokens.newRefreshToken();
    expect(first).not.toBe(second);
    expect(first.length).toBeGreaterThanOrEqual(64);
    expect(tokens.hashToken(first)).not.toBe(first);
    expect(tokens.hashToken(first)).toHaveLength(64);
    expect(tokens.hashToken(first)).toBe(tokens.hashToken(first));
  });
});
