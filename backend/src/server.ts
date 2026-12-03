import http from 'node:http';
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import compression from 'compression';
import rateLimit from 'express-rate-limit';
import mongoose from 'mongoose';
import { Server } from 'socket.io';
import { ZodError } from 'zod';
import { env, allowedOrigins } from './config/env';
import { authRouter } from './routes/auth';
import { animeRouter } from './routes/anime';
import { commentsRouter } from './routes/comments';
import { memberRouter } from './routes/member';
import { adminRouter, communityRouter } from './routes/community';
import { configureSockets } from './sockets';

export const app = express();
app.disable('x-powered-by');
app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
app.use(cors({ origin(origin, callback) { if (!origin || allowedOrigins.includes(origin)) callback(null, true); else callback(new Error('Origin is not allowed by CORS')); }, credentials: true }));
app.use(compression()); app.use(express.json({ limit: '32kb', strict: true }));
app.use('/api', rateLimit({ windowMs: 60_000, limit: 120, standardHeaders: 'draft-7', legacyHeaders: false }));
app.get('/health', (_req, res) => res.status(mongoose.connection.readyState === 1 ? 200 : 503).json({ status: mongoose.connection.readyState === 1 ? 'ok' : 'degraded', database: mongoose.connection.readyState === 1 ? 'connected' : 'disconnected', timestamp: new Date().toISOString() }));
app.use('/api/auth', authRouter);
app.use('/api/anime', animeRouter);
app.use('/api/comments', commentsRouter);
app.use('/api/member', memberRouter);
app.use('/api/community', communityRouter);
app.use('/api/admin', adminRouter);
app.use((req, res) => res.status(404).json({ error: `Route not found: ${req.method} ${req.path}` }));
app.use((error: unknown, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
  if (error instanceof ZodError) { res.status(400).json({ error: 'Invalid request', details: error.issues.map(({ path, message }) => ({ field: path.join('.'), message })) }); return; }
  if (error instanceof mongoose.Error.ValidationError) { res.status(400).json({ error: 'Validation failed', details: Object.values(error.errors).map((issue) => issue.message) }); return; }
  if (error instanceof mongoose.mongo.MongoServerError && error.code === 11000) { res.status(409).json({ error: 'A record with this value already exists' }); return; }
  if (error instanceof Error && error.message === 'Origin is not allowed by CORS') { res.status(403).json({ error: error.message }); return; }
  console.error('Request failed:', error);
  res.status(500).json({ error: 'Internal server error' });
});

async function start(): Promise<void> {
  await mongoose.connect(env.MONGODB_URI, { serverSelectionTimeoutMS: 10_000 });
  const server = http.createServer(app);
  const io = new Server(server, { cors: { origin: allowedOrigins, credentials: true }, maxHttpBufferSize: 1e6, transports: ['websocket', 'polling'] });
  app.set('io', io);
  configureSockets(io);
  server.listen(env.PORT, '0.0.0.0', () => console.info(`Animeku API listening on port ${env.PORT}`));
  const shutdown = async () => { await new Promise<void>((resolve) => io.close(() => resolve())); await mongoose.disconnect(); process.exit(0); };
  process.on('SIGTERM', () => void shutdown()); process.on('SIGINT', () => void shutdown());
}
if (require.main === module) start().catch((error: unknown) => { console.error('Startup failed:', error); process.exitCode = 1; });
