import 'dotenv/config';
import { z } from 'zod';

const schema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(8080),
  MONGODB_URI: z.string().min(1),
  JWT_ACCESS_SECRET: z.string().min(32),
  JWT_REFRESH_SECRET: z.string().min(32),
  GOOGLE_CLIENT_ID: z.string().min(1),
  CORS_ALLOWED_ORIGINS: z.string().default('http://localhost:3000,http://localhost:5000'),
  API_BASE_URL: z.string().url().default('https://api.nexadev.my.id/animasu'),
  ADMIN_BOOTSTRAP_SECRET: z.string().min(32).optional()
});

const parsed = schema.safeParse(process.env);
if (!parsed.success) {
  const names = parsed.error.issues.map((issue) => issue.path.join('.')).join(', ');
  throw new Error(`Invalid server configuration. Check required environment values: ${names}`);
}
export const env = parsed.data;
export const allowedOrigins = env.CORS_ALLOWED_ORIGINS.split(',').map((origin) => origin.trim()).filter(Boolean);
