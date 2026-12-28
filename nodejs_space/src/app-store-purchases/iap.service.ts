 import { Injectable, Logger, BadRequestException } from '@nestjs/common'; import { PrismaService } from '../prisma/prisma.service'; import { verifyAppleJws } from './apple-jws'; /**

* IAP Service — verifies App Store (StoreKit 2) purchases for real.

*

* The app sends the signed transaction (JWS) it received from StoreKit. We verify the JWS
* signature and certificate chain against Apple's pinned root offline (no Apple network call),
* confirm the bundle id matches this app, then persist the subscription so entitlement survives
* server restarts. `hasActiveSubscription` reads purely from the database.

*

* Subscription product ids that count as "premium".

*/

const PREMIUM_PRODUCT_IDS = new Set(['premium.monthly', 'premium.yearly']); @Injectable() export class IapService { private readonly logger = new Logger(IapService.name); constructor(private prisma: PrismaService) {} /** True if the user holds a non-revoked premium subscription that has not expired. */ async hasActiveSubscription(userId: string): Promise<boolean> { const now = new Date(); const sub = await this.prisma.subscription.findFirst({ where: { userId, revoked: false, productId: { in: Array.from(PREMIUM_PRODUCT_IDS) }, OR: [{ expiresDate: null }, { expiresDate: { gt: now } }], }, orderBy: { expiresDate: 'desc' }, }); return !!sub; } /**

* Verify a StoreKit 2 signed transaction and record/refresh the subscription.
* Throws BadRequestException when the JWS cannot be trusted or is for the wrong app.

*/

async verifyTransaction(

userId: string,

148 / 316

nodejs_space/src/app-store-purchases/iap.service.ts

signedTransaction: string,

): Promise<{ isPremium: boolean }> {

if (!signedTransaction || typeof signedTransaction !== 'string') { throw new BadRequestException('Missing signed transaction'); } let payload; try { payload = verifyAppleJws(signedTransaction); } catch (err: any) { this.logger.warn(`Rejected App Store transaction: ${err?.message}`); throw new BadRequestException('The App Store purchase could not be verified.'); } // The transaction must be for THIS app.

const expectedBundleId = process.env.IOS_BUNDLE_ID;

if (!expectedBundleId) {

this.logger.error('IOS_BUNDLE_ID is not set; cannot validate App Store transactions.'); throw new BadRequestException('Purchase verification is not configured.'); } if (payload.bundleId !== expectedBundleId) { this.logger.warn( `Transaction bundleId ${payload.bundleId} does not match ${expectedBundleId}`, ); throw new BadRequestException('This purchase does not belong to this app.'); } if (!payload.originalTransactionId || !payload.productId) { throw new BadRequestException('Incomplete transaction information.'); } const expiresDate = payload.expiresDate ? new Date(payload.expiresDate) : null; const purchaseDate = payload.purchaseDate ? new Date(payload.purchaseDate) : null; const revoked = !!payload.revocationDate; // Persist by originalTransactionId so renewals/refunds update the same row, idempotently.

await this.prisma.subscription.upsert({

where: { originalTransactionId: payload.originalTransactionId }, create: { userId, originalTransactionId: payload.originalTransactionId, productId: payload.productId, purchaseDate, expiresDate, revoked, environment: payload.environment ?? null, }, update: { userId, productId: payload.productId, purchaseDate, expiresDate, revoked, environment: payload.environment ?? null, }, }); const isPremium = PREMIUM_PRODUCT_IDS.has(payload.productId) && !revoked && (expiresDate === null || expiresDate > new Date()); this.logger.log( `Verified ${payload.productId} for user ${userId} (expires ${expiresDate?.toISOString() ?? 'n/a'}, revoked=${revo ked})`, ); return { isPremium }; } } 