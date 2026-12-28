 // System-managed by the configure_in_app_purchases tool. Do not edit -- call the tool again instead.

import { Module } from '@nestjs/common';

import { PrismaModule } from '../prisma/prisma.module';

import { AppStoreNotificationsController } from './app-store-notifications.controller'; import { AppStorePurchasesService } from './app-store-purchases.service'; @Module({ imports: [PrismaModule], controllers: [AppStoreNotificationsController], providers: [AppStorePurchasesService], exports: [AppStorePurchasesService], }) export class AppStorePurchasesModule {} 