import readline from 'node:readline/promises';
import { stdin as input, stdout as output } from 'node:process';
import mongoose from 'mongoose';
import { env } from '../config/env';
import { AuditLog, User } from '../models';

async function main(): Promise<void> {
  const email = process.env.BOOTSTRAP_ADMIN_EMAIL?.trim().toLowerCase();
  if (!env.ADMIN_BOOTSTRAP_SECRET || !email) throw new Error('Set ADMIN_BOOTSTRAP_SECRET and BOOTSTRAP_ADMIN_EMAIL in the protected environment.');
  const terminal = readline.createInterface({ input, output });
  const entered = await terminal.question('Enter the bootstrap secret to continue: ');
  terminal.close();
  if (entered !== env.ADMIN_BOOTSTRAP_SECRET) throw new Error('Bootstrap secret did not match.');
  await mongoose.connect(env.MONGODB_URI);
  try {
    if (await User.exists({ role: 'admin' })) throw new Error('An administrator already exists; bootstrap is one-time only.');
    const user = await User.findOneAndUpdate({ email }, { $set: { role: 'admin', verified: 'administrator' } }, { new: true });
    if (!user) throw new Error('No account found. Sign in with Google once before bootstrapping the administrator.');
    await AuditLog.create({ actorId: user._id, action: 'admin.bootstrap', targetId: user._id, metadata: { email } });
    console.info(`Administrator role granted to ${email}.`);
  } finally { await mongoose.disconnect(); }
}
main().catch((error: unknown) => { console.error('Admin bootstrap failed:', error); process.exitCode = 1; });
