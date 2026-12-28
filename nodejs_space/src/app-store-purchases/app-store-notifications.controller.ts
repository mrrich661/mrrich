 // System-managed by the configure_in_app_purchases tool. Do not edit -- call the tool again instead.

import { BadRequestException, Body, Controller, HttpCode, Post } from '@nestjs/common'; import { AppStorePurchasesService } from './app-store-purchases.service'; // Apple posts App Store Server Notifications here; the TestFlight build registers this URL in App Store // Connect. Public on purpose: Apple's signature on signedPayload is the authentication.

@Controller('api/app-store/notifications')

export class AppStoreNotificationsController {

constructor(private readonly purchases: AppStorePurchasesService) {} @Post() @HttpCode(200) 140 / 316 nodejs_space/src/app-store-purchases/app-store-notifications.controller.ts async receive(@Body() body: { signedPayload?: string }): Promise<{ ok: true }> { if (!body || typeof body.signedPayload !== 'string') { throw new BadRequestException('signedPayload is required'); } await this.purchases.handleNotification(body.signedPayload); return { ok: true }; } } 