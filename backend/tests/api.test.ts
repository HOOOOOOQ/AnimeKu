import { beforeAll, describe, expect, it } from 'vitest';
import request from 'supertest';

process.env.MONGODB_URI = 'mongodb://127.0.0.1:27017/animeku-test';
process.env.JWT_ACCESS_SECRET = 'test-access-secret-with-more-than-thirty-two-characters';
process.env.JWT_REFRESH_SECRET = 'test-refresh-secret-with-more-than-thirty-two-characters';
process.env.GOOGLE_CLIENT_ID = 'test-client.apps.googleusercontent.com';

let app: typeof import('../src/server').app;
beforeAll(async () => { ({ app } = await import('../src/server')); });

describe('API request handling without external services', () => {
  it('reports database readiness instead of claiming a disconnected DB is healthy', async () => {
    const response = await request(app).get('/health');
    expect(response.status).toBe(503);
    expect(response.body.status).toBe('degraded');
  });
  it('rejects unsupported catalog queries before calling the upstream', async () => {
    const response = await request(app).get('/api/anime?arbitrary=value');
    expect(response.status).toBe(400);
    expect(response.body.error).toContain('supported anime query');
  });
  it('validates Google tokens before any account is issued', async () => {
    const response = await request(app).post('/api/auth/google').send({ idToken: 'too-short' });
    expect(response.status).toBe(400);
    expect(response.body.error).toBe('Invalid request');
  });
  it('protects member, admin, and comment writes from unauthenticated requests', async () => {
    const [member, admin, comment] = await Promise.all([
      request(app).get('/api/member/favorites'),
      request(app).get('/api/admin/dashboard'),
      request(app).post('/api/comments').send({ animeUrl: 'https://catalog.example/anime/1', episodeUrl: 'https://catalog.example/episode/1', content: 'Nice episode!' }),
    ]);
    expect(member.status).toBe(401);
    expect(admin.status).toBe(401);
    expect(comment.status).toBe(401);
  });
  it('returns a consistent JSON 404 for unknown routes', async () => {
    const response = await request(app).get('/does-not-exist');
    expect(response.status).toBe(404);
    expect(response.body.error).toContain('Route not found');
  });
});
