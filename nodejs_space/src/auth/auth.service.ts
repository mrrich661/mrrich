 import { Injectable, ConflictException, UnauthorizedException, BadRequestException, } from '@nestjs/common'; import { JwtService } from '@nestjs/jwt'; import * as bcryptjs from 'bcryptjs'; import { PrismaService } from '../prisma/prisma.service'; import { EmailService } from '../jobs/email.service'; const RESET_CODE_TTL_MS = 30 * 60 * 1000; // 30 minutes @Injectable() export class AuthService { constructor( private prisma: PrismaService, private jwtService: JwtService, private emailService: EmailService, ) {} private normalizeEmail(email: string): string { if (typeof email !== 'string') throw new BadRequestException('Enter a valid email address'); const normalized = email.trim().toLowerCase(); if (normalized.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalized)) { 154 / 316 nodejs_space/src/auth/auth.service.ts throw new BadRequestException('Enter a valid email address'); } return normalized; } private async usersWithEmail(email: string) { // Preserve access to accounts created before normalization. Never merge users.

const candidates = await this.prisma.user.findMany({

where: { email: { contains: email, mode: 'insensitive' } },

});

return candidates.filter(user => user.email.trim().toLowerCase() === email); } private assertStrongPassword(password: string) { if (typeof password !== 'string' || password.length < 8) { throw new BadRequestException('Password must be at least 8 characters'); } } async changePassword(userId: string, currentPassword: string, newPassword: string) { const user = await this.prisma.user.findUnique({ where: { id: userId } }); if (!user) throw new UnauthorizedException('User not found'); const valid = await bcryptjs.compare(currentPassword, user.password); if (!valid) throw new UnauthorizedException('Current password is incorrect'); this.assertStrongPassword(newPassword); const hash = await bcryptjs.hash(newPassword, 10); await this.prisma.user.update({ where: { id: userId }, data: { password: hash } }); return { success: true }; } // Always returns success so the endpoint never reveals whether an email is registered.

async requestPasswordReset(email: string) {

const normalized = (email || '').trim().toLowerCase();

const user = await this.prisma.user.findUnique({ where: { email: normalized } }); if (user) { // 6-digit numeric code, easy to type on a phone.

const code = String(Math.floor(100000 + Math.random() * 900000)); const codeHash = await bcryptjs.hash(code, 10); // Invalidate any outstanding codes for this user.

await this.prisma.passwordReset.updateMany({

where: { userId: user.id, usedAt: null },

data: { usedAt: new Date() },

});

await this.prisma.passwordReset.create({

data: {

userId: user.id,

codeHash,

expiresAt: new Date(Date.now() + RESET_CODE_TTL_MS),

},

});

const html =

`<p>Hi ${user.name || ''},</p>` +

`<p>Your Congress Tracker password reset code is:</p>` +

`<p style="font-size:28px;font-weight:bold;letter-spacing:4px">${code}</p>` + `<p>This code expires in 30 minutes. If you didn't request it, you can ignore this email.</p>`; await this.emailService.sendEmail(normalized, 'Your Congress Tracker reset code', html); } return { success: true }; } async resetPassword(email: string, code: string, newPassword: string) { const normalized = (email || '').trim().toLowerCase(); this.assertStrongPassword(newPassword); const user = await this.prisma.user.findUnique({ where: { email: normalized } }); if (!user) throw new BadRequestException('Invalid or expired code'); const reset = await this.prisma.passwordReset.findFirst({ where: { userId: user.id, usedAt: null, expiresAt: { gt: new Date() } }, orderBy: { createdAt: 'desc' }, }); if (!reset) throw new BadRequestException('Invalid or expired code'); const match = await bcryptjs.compare((code || '').trim(), reset.codeHash); if (!match) throw new BadRequestException('Invalid or expired code'); 155 / 316 nodejs_space/src/auth/auth.service.ts const hash = await bcryptjs.hash(newPassword, 10); await this.prisma.$transaction([ this.prisma.user.update({ where: { id: user.id }, data: { password: hash } }), this.prisma.passwordReset.update({ where: { id: reset.id }, data: { usedAt: new Date() } }), ]); return { success: true }; } async signup(email: string, password: string, name: string) { email = this.normalizeEmail(email); this.assertStrongPassword(password); if (typeof name !== 'string' || !name.trim()) throw new BadRequestException('Enter your name'); name = name.trim(); const existing = await this.usersWithEmail(email); if (existing.length) throw new ConflictException('Email already registered'); const hash = await bcryptjs.hash(password, 10); const user = await this.prisma.user.create({ data: { email, password: hash, name, preference: { create: {} }, }, }).catch((error: unknown) => { if (error && typeof error === 'object' && 'code' in error && error.code === 'P2002') { throw new ConflictException('Email already registered'); } throw error; }); const token = this.jwtService.sign({ sub: user.id, email: user.email }); return { token, user: { id: user.id, email: user.email, name: user.name }, }; } async login(email: string, password: string) { email = this.normalizeEmail(email); if (typeof password !== 'string' || !password) throw new BadRequestException('Enter your password'); const candidates = await this.usersWithEmail(email); const user = candidates.find(candidate => candidate.email === email) ?? (candidates.length === 1 ? candidates[0] : undefined); if (!user) throw new UnauthorizedException('Invalid credentials'); const valid = await bcryptjs.compare(password, user.password); if (!valid) throw new UnauthorizedException('Invalid credentials'); const token = this.jwtService.sign({ sub: user.id, email: user.email }); return { token, user: { id: user.id, email: user.email, name: user.name }, }; } async getUser(userId: string) { const user = await this.prisma.user.findUnique({ where: { id: userId } }); if (!user) throw new UnauthorizedException('User not found'); return { id: user.id, email: user.email, name: user.name }; } async deleteAccount(userId: string) { await this.prisma.user.delete({ where: { id: userId } }); return { success: true }; } } 