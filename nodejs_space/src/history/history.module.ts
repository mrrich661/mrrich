 import { Module } from '@nestjs/common'; import { CongressModule } from '../congress/congress.module'; import { HistoryController } from './history.controller'; import { HistoryService } from './history.service'; import { IapModule } from '../app-store-purchases/iap.module'; @Module({ imports: [CongressModule, IapModule], controllers: [HistoryController], providers: [HistoryService], exports:
 [HistoryService] })

export class HistoryModule {}

