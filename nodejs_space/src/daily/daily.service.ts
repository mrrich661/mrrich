 import { Injectable, Logger } from '@nestjs/common'; import { PrismaService } from '../prisma/prisma.service'; import { BillHelper } from '../congress/bill.helper'; import { ImpactService } from '../impact/impact.service'; import { CongressService } from '../congress/congress.service'; import { CitizenSummaryService } from '../congress/citizen-summary.service'; import { TtlCache } from '../feed/ttl-cache'; import { congressGovUrl } from '../history/history.service'; const RANK: Record<string, number> = { became_law: 0, to_president: 1, passed_senate: 2, passed_house: 2 }; const LABEL: Record<string, string> = { became_law: 'Became law', to_president: "Sent to the President", passed_senate: 'Passed the Senate', passed_house: 'Passed the House', }; /** The Daily Feed "2-minute check": top 3 real stories from the latest day with floor action. */ @Injectable() export class DailyService { private readonly logger = new Logger(DailyService.name); private cache = new TtlCache<any>(); constructor(private prisma: PrismaService, private billHelper: BillHelper, private impact: ImpactService, private citizenSummary: CitizenSummaryService, private congress: CongressService) { congress.registerSyncListener(() => this.cache.clear()); } async brief() { // Do not hold the feed response open while a repair scans Congress.gov.

void this.congress.ensureFreshness().catch(() => this.logger.error('Daily feed freshness repair failed; retry pendi ng')); // Read the latest persisted event on every request. This also invalidates caches // on OTHER instances when a scheduler/backfill writes to the shared database.

const latest = await this.prisma.billEvent.findFirst({ orderBy: [{ actionDate: 'desc' }, { createdAt: 'desc' }, { i d: 'desc' }] }); if (!latest) return { dataThrough: null, stories: [] }; return this.cache.get(`brief:${latest.actionDate.toISOString()}:${latest.id}`, () => this.buildBrief(latest)); } private async buildBrief(latest: { actionDate: Date }) { // Look back 7 days from the latest activity so a quiet day still yields 3 stories.

const since = new Date(latest.actionDate.getTime() - 7 * 86400000); const events = await this.prisma.billEvent.findMany({ where: { actionDate: { gte: since }, eventType: { in: Object.keys(RANK) as any } }, include: { bill: true }, orderBy: { actionDate: 'desc' }, }); const seen = new Set<string>(); 180 / 316 nodejs_space/src/daily/daily.service.ts const picked = events .sort((a, b) => b.actionDate.getTime() - a.actionDate.getTime() || RANK[a.eventType] - RANK[b.eventType] || a.bil lId.localeCompare(b.billId)) .filter((e) => (seen.has(e.billId) ? false : (seen.add(e.billId), true))) .slice(0, 6); // Parallel, bounded lookups: one stalled/failed summary cannot block all stories.

const candidates = await Promise.all(picked.map(async e => {

const b = e.bill;

let meaning: string | null = b.citizenSummary ?? null;

if (!meaning) {

try {

meaning = await this.boundedMeaning(b);

} catch {

this.logger.warn(`Skipping failed summary/story ${b.billKey}`); return null; } } return { billId: b.billKey, displayNumber: this.billHelper.displayNumber(b.billType, b.billNumber), title: b.title, status: LABEL[e.eventType], eventType: e.eventType, actionDate: e.actionDate.toISOString().slice(0, 10), actionText: e.actionText, sponsor: b.sponsorName ?? null, whatItMeans: meaning, url: congressGovUrl(b.congress, b.billType, b.billNumber), }; })); const stories = candidates.filter(story => story !== null).slice(0, 3); return { dataThrough: latest.actionDate.toISOString().slice(0, 10), stories }; } private async boundedMeaning(bill: any): Promise<string | null> { let timer: ReturnType<typeof setTimeout> | undefined; const summary = async () => { if (!bill.summaryText) { const summaries = await this.congress.fetchBillSummaries(bill.congress, bill.billType, bill.billNumber); const newest = summaries.sort((a, b) => String(b.updateDate ?? '').localeCompare(String(a.updateDate ?? '')))[0 ]; const text = this.billHelper.stripHtml(newest?.text); if (!text) return null; // Official summary not yet published; don't invent one.

await this.prisma.bill.update({ where: { billKey: bill.billKey }, data: { summaryText: text } }); } return this.citizenSummary.ensureCitizenSummary(bill.billKey); }; try { return await Promise.race([ summary(), new Promise<null>(resolve => { timer = setTimeout(() => { this.logger.warn(`Summary deadline ${bill.billKey}; serving official story without optional meaning`); resolve(null); }, 8000); }), ]); } finally { if (timer) clearTimeout(timer); } } } 