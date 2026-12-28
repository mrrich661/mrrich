 import { Injectable, Logger } from '@nestjs/common'; import { PrismaService } from '../prisma/prisma.service'; import { BillHelper } from '../congress/bill.helper'; import { congressGovUrl, HistoryService } from '../history/history.service'; const FISCAL = 'https://api.fiscaldata.treasury.gov/services/api/fiscal_service'; // U.S. Census Bureau Vintage 2024 resident population estimate, July 1, 2024.

const US_POPULATION = 340_110_988;

// Bills that spend or set spending (not program reauthorizations).

const SPENDING_WORDS = /appropriations?\b|supplemental|rescission|budget for the United States|debt limit|reconciliatio n|spending|funding/i; 185 / 316 nodejs_space/src/fiscal/fiscal.service.ts @Injectable() export class FiscalService { private readonly logger = new Logger(FiscalService.name); private cache: { at: number; data: any } | null = null; constructor( private prisma: PrismaService, private billHelper: BillHelper, private history: HistoryService, ) {} private async get(path: string, params: Record<string, string>): Promise<any[]> { const url = new URL(`${FISCAL}${path}`); for (const [k, v] of Object.entries(params)) url.searchParams.set(k, v); try { const res = await fetch(url.toString(), { signal: AbortSignal.timeout(25000) }); if (!res.ok) { this.logger.warn(`Treasury ${res.status} ${path}`); return []; } return (await res.json())?.data ?? []; } catch (e) { this.logger.error(`Treasury fetch failed ${path}`, e as any); return []; } } /** Federal spending, revenue, deficit and the per-category "tax receipt" (latest full fiscal year + FYTD). */ async summary() { if (this.cache && Date.now() - this.cache.at < 6 * 3600e3) return this.cache.data; // Latest September (end of fiscal year) record in MTS table 9 = full fiscal year by function.

const latest = await this.get('/v1/accounting/mts/mts_table_9', { sort: '-record_date', 'page[size]': '1' }); const latestDate: string | undefined = latest[0]?.record_date; if (!latestDate) return { available: false }; const latestYear = Number(latestDate.slice(0, 4)); const fyEndYear = Number(latestDate.slice(5, 7)) >= 9 ? latestYear : latestYear - 1; const fyEnd = `${fyEndYear}-09-30`; const [fyRows, ytdRows, debt] = await Promise.all([ this.get('/v1/accounting/mts/mts_table_9', { filter: `record_date:eq:${fyEnd}`, 'page[size]': '100' }), this.get('/v1/accounting/mts/mts_table_9', { filter: `record_date:eq:${latestDate}`, 'page[size]': '100' }), this.get('/v2/accounting/od/debt_to_penny', { sort: '-record_date', 'page[size]': '1' }), ]); const parse = (rows: any[]) => { // Rows are ordered by src_line_nbr: receipts lines (2..12), outlays lines (14..33).

const sorted = [...rows].sort((a, b) => Number(a.src_line_nbr) - Number(b.src_line_nbr)); const totalIdx = sorted.filter((r) => r.classification_desc === 'Total'); const receiptsTotal = Number(totalIdx[0]?.current_fytd_rcpt_outly_amt ?? 0); const outlaysTotal = Number(totalIdx[1]?.current_fytd_rcpt_outly_amt ?? 0); const outlayLines = sorted.filter( (r) => Number(r.src_line_nbr) >= 14 && Number(r.src_line_nbr) <= 32 && r.current_fytd_rcpt_outly_amt !== 'null'  && r.sequence_level_nbr === '2', ); const receiptLines = sorted.filter( (r) => Number(r.src_line_nbr) >= 2 && Number(r.src_line_nbr) <= 11 && r.current_fytd_rcpt_outly_amt !== 'null' && r.classification_desc !== 'Total', ); return { receipts: receiptsTotal, outlays: outlaysTotal, deficit: outlaysTotal - receiptsTotal, byFunction: outlayLines .map((r) => ({ category: r.classification_desc, amount: Number(r.current_fytd_rcpt_outly_amt) })) .filter((x) => x.amount > 0) .sort((a, b) => b.amount - a.amount), bySource: receiptLines .map((r) => ({ source: r.classification_desc.replace(/:$/, ''), amount: Number(r.current_fytd_rcpt_outly_amt)  })) .filter((x) => x.amount > 0) .sort((a, b) => b.amount - a.amount), }; }; const fy = parse(fyRows); 186 / 316 nodejs_space/src/fiscal/fiscal.service.ts const ytd = parse(ytdRows); const positiveTotal = fy.byFunction.reduce((s, x) => s + x.amount, 0); const data = { available: true, fiscalYear: fyEndYear, fiscalYearLabel: `FY${fyEndYear} (Oct 1, ${fyEndYear - 1} – Sep 30, ${fyEndYear})`, spending: fy.outlays, revenue: fy.receipts, deficit: fy.deficit, perPerson: { spending: Math.round(fy.outlays / US_POPULATION), revenue: Math.round(fy.receipts / US_POPULATION), deficit: Math.round(fy.deficit / US_POPULATION), population: US_POPULATION, populationSource: 'U.S. Census Bureau, Vintage 2024 estimate (July 1, 2024)', }, // Share of every federal dollar spent, by budget function — used for the personal tax receipt.

receipt: fy.byFunction.map((x) => ({ ...x, share: Math.round((x.amount / positiveTotal) * 10000) / 10000 })), revenueSources: fy.bySource, yearToDate: { throughDate: latestDate, spending: ytd.outlays, revenue: ytd.receipts, deficit: ytd.deficit, }, nationalDebt: debt[0] ? { total: Number(debt[0].tot_pub_debt_out_amt), asOf: debt[0].record_date, perPerson: Math.round(Number(debt[0 ].tot_pub_debt_out_amt) / US_POPULATION) } : null, sources: ['U.S. Treasury Monthly Treasury Statement, Table 9', 'U.S. Treasury Debt to the Penny'], }; this.cache = { at: Date.now(), data }; return data; } /**

* Spending bills moving now: spending-related bills with floor action in the last 90 days
* (synced bill database), plus spending laws enacted in the last 12 months (live Congress.gov).

*/

async spendingBills() {

const since = new Date(Date.now() - 90 * 24 * 3600e3);

const bills = await this.prisma.bill.findMany({

where: { latestActionDate: { gte: since } },

orderBy: { latestActionDate: 'desc' },

take: 1000,

});

const moving = bills

.filter((b) => SPENDING_WORDS.test(b.title || ''))

.map((b) => ({

billId: b.billKey,

displayNumber: this.billHelper.displayNumber(b.billType, b.billNumber), title: b.title, latestAction: b.latestActionText ?? null, latestActionDate: b.latestActionDate ? new Date(b.latestActionDate).toISOString().slice(0, 10) : null, becameLaw: !!b.lawNumber, congressGovUrl: congressGovUrl(b.congress, b.billType, b.billNumber), })); let enacted: typeof moving = []; try { const yearAgo = new Date(Date.now() - 365 * 24 * 3600e3).toISOString().slice(0, 10); const laws = await this.history.lawsOfCongress(this.history.currentCongress()); enacted = laws .filter((l: any) => l.date >= yearAgo && SPENDING_WORDS.test(l.title || '')) .map((l: any) => { const [c, t, n] = String(l.id).split('-'); return { billId: l.id, displayNumber: this.billHelper.displayNumber(t, Number(n)), title: l.title, latestAction: `Became Public Law ${l.lawNumber}`, latestActionDate: l.date, becameLaw: true, congressGovUrl: congressGovUrl(Number(c), t, Number(n)), }; }); } catch (e) { 187 / 316 nodejs_space/src/fiscal/fiscal.service.ts this.logger.warn(`enacted spending laws: ${(e as Error).message}`); } const seen = new Set<string>(); const items = [...moving, ...enacted] .filter((x) => (seen.has(x.billId) ? false : (seen.add(x.billId), true))) .sort((a, b) => (b.latestActionDate ?? '').localeCompare(a.latestActionDate ?? '')) .slice(0, 15); return { items, note: 'Per-person cost is shown only when the Congressional Budget Office has published a score. Tap a bill to op en it on Congress.gov, where CBO cost estimates are posted.', }; } } 