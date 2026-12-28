

import { PrismaClient } from '@prisma/client';

import * as bcryptjs from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {

const hash = await bcryptjs.hash('<REDACTED_SEED_PASSWORD>', 10); const user = await prisma.user.upsert({ where: { email: 'abacus-13e20798@example.com' }, 136 / 316 nodejs_space/prisma/seed.ts update: {}, create: { email: 'abacus-13e20798@example.com', password: hash, name: 'Test User', }, }); await prisma.userPreference.upsert({ where: { userId: user.id }, update: {}, create: { userId: user.id, digestEnabled: false, pushAlertsEnabled: false, }, }); // Ensure SyncState row exists await prisma.syncState.upsert({ where: { id: 'bills' }, update: {}, create: { id: 'bills' }, }); console.log('Seed complete'); } main() .catch((e) => { console.error(e); process.exit(1); }) .finally(async () => { await prisma.$disconnect(); }); 