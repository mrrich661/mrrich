 import { Injectable, Logger, BadRequestException, OnModuleInit } from '@nestjs/common'; import { PrismaService } from '../prisma/prisma.service'; import { StripeCheckoutService } from '../stripe-checkout/stripe-checkout.service'; /**

* Web membership billing for Follow Congress (published by Michael Richardi).

*

* Premium is sold on the web through the PLATFORM-MANAGED Stripe Checkout module
* (src/stripe-checkout). The managed module only does ONE-TIME order payments, so a
* web membership is a one-time TERM purchase: $4.99 buys one month of Premium,
* $39.99 buys one year. (Auto-renewing recurring billing is not offered by the
* managed payment path; auto-renew is available only through Apple IAP inside the
* iOS app.)

*

* When a membership order is paid, this service grants Premium by writing into the
* SAME `subscription` table the app reads (productId premium.monthly / premium.yearly),
* so a web buyer's account is Premium everywhere (web + iOS app, matched by account).

*/

const PLAN_INFO: Record<'monthly' | 'yearly', { productId: string; amountCents: number; label: string; months: number } > = { monthly: { productId: 'premium.monthly', amountCents: 499, label: 'Follow Congress Premium \u2014 1 Month', months: 1  }, yearly: { productId: 'premium.yearly', amountCents: 3999, label: 'Follow Congress Premium \u2014 1 Year', months: 12 }, }; @Injectable() export class BillingService implements OnModuleInit { private readonly logger = new Logger(BillingService.name); constructor( private prisma: PrismaService, private payments: StripeCheckoutService, ) {} onModuleInit(): void { // The ONLY place a membership order's payment status changes, and the only place // Premium is granted/revoked from a web payment. Runs inside the order's lock.

this.payments.onPaymentChanged(async (orderId, status, tx, firstPaid) => { const order = await tx.membershipOrder.findUnique({ where: { id: orderId } }); if (!order) return; // not one of our membership orders await tx.membershipOrder.update({ where: { id: orderId }, data: { paymentStatus: status } }); const info = PLAN_INFO[(order.plan as 'monthly' | 'yearly')] || PLAN_INFO.monthly; 158 / 316 nodejs_space/src/billing/billing.service.ts const key = `stripe:${orderId}`; if (firstPaid) { const expires = new Date(); expires.setMonth(expires.getMonth() + info.months); await tx.subscription.upsert({ where: { originalTransactionId: key }, create: { userId: order.userId, originalTransactionId: key, productId: info.productId, purchaseDate: new Date(), expiresDate: expires, revoked: false, environment: this.mode === 'live' ? 'StripeLive' : 'StripeTest', }, update: { revoked: false, expiresDate: expires, productId: info.productId }, }); this.logger.log(`Membership order ${orderId} paid \u2014 granted ${info.productId} to user ${order.userId}`); } else if (status === 'refunded') { await tx.subscription.updateMany({ where: { originalTransactionId: key }, data: { revoked: true } }); this.logger.log(`Membership order ${orderId} refunded \u2014 revoked Premium for user ${order.userId}`); } }); } get enabled(): boolean { return !!(process.env.STRIPE_SECRET_KEY || '').trim(); } get mode(): string { const k = (process.env.STRIPE_SECRET_KEY || '').trim(); if (!k) return 'disabled'; return k.startsWith('sk_live') || k.startsWith('rk_live') ? 'live' : 'test'; } /** Create a pending membership order with the price read from the server (never the request). */ async createOrder(userId: string, plan: 'monthly' | 'yearly'): Promise<{ orderId: string; plan: string; amountCents:
number }> {

const info = PLAN_INFO[plan];

const order = await this.prisma.membershipOrder.create({

data: { userId, plan, amountCents: info.amountCents, paymentStatus: 'pending' }, }); return { orderId: order.id, plan, amountCents: info.amountCents }; } /** Open (or re-open) the managed Stripe Checkout for a pending/expired order. */ async checkoutOrder(userId: string, orderId: string, email: string): Promise<{ url: string }> { const order = await this.prisma.membershipOrder.findUnique({ where: { id: orderId } }); if (!order || order.userId !== userId) throw new BadRequestException('Membership order not found.'); if (!['pending', 'expired'].includes(order.paymentStatus)) { throw new BadRequestException(`This membership is already ${order.paymentStatus}.`); } const info = PLAN_INFO[(order.plan as 'monthly' | 'yearly')] || PLAN_INFO.monthly; return this.payments.createCheckout({ orderId: order.id, userId, customerEmail: email, lineItems: [{ name: info.label, unitAmountCents: info.amountCents, quantity: 1 }], orderTotalCents: order.amountCents, }); } } 