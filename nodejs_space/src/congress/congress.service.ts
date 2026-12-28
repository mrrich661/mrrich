 import { Injectable, Logger, OnModuleInit, OnModuleDestroy } from '@nestjs/common'; import { PrismaService } from '../prisma/prisma.service'; import { BillHelper } from './bill.helper'; import { Prisma } from '@prisma/client'; import pLimit from 'p-limit'; import { senateMembers, senateMenu } from './senate-xml'; import { CitizenSummaryService } from './citizen-summary.service'; const CURRENT_CONGRESS = 119; const API_BASE = 'https://api.congress.gov/v3'; interface CongressBill { congress: number; type: string; number: number; title: string; latestAction?: { actionDate: string; text: string }; introducedDate?: string; sponsors?: any[]; url?: string; } @Injectable() export class CongressService implements OnModuleInit, OnModuleDestroy { private readonly logger = new Logger(CongressService.name); private syncInFlight?: Promise<{ synced: number; events: number }>; private freshnessInFlight?: Promise<void>; private lastFreshnessCheck = 0; private freshnessTimer?: ReturnType<typeof setInterval>; onModuleInit() { // The external scheduler wakes the service; this also protects active instances // and deployments when that scheduler is absent or paused.

168 / 316

nodejs_space/src/congress/congress.service.ts

this.freshnessTimer = setInterval(() => {

void this.ensureFreshness().catch(() => this.logger.error('Bill freshness check failed; will retry')); }, 30 * 60_000); this.freshnessTimer.unref(); } onModuleDestroy() { if (this.freshnessTimer) clearInterval(this.freshnessTimer); } ensureFreshness(): Promise<void> { if (this.freshnessInFlight) return this.freshnessInFlight; if (Date.now() - this.lastFreshnessCheck < 30 * 60_000) return Promise.resolve(); this.lastFreshnessCheck = Date.now(); const task = this.checkFreshness().catch(err => { this.lastFreshnessCheck = 0; throw err; }).finally(() => { this.freshnessInFlight = undefined; }); this.freshnessInFlight = task; return task; } private async checkFreshness() { const latest = await this.prisma.billEvent.findFirst({ orderBy: { actionDate: 'desc' } }); const state = await this.prisma.syncState.findUnique({ where: { id: 'bills' } }); const anchor = latest?.actionDate ?? new Date(Date.now() - 14 * 86400000); const since = new Date(anchor.getTime() - 2 * 86400000); const rows = await this.fetchUpdatedBills(since); const newest = this.newestAction(rows); const lag = newest ? (new Date(newest).getTime() - anchor.getTime()) / 86400000 : 0; if (!latest || lag > 2) { this.logger.error(`Bill feed stale: dataThrough=${latest?.actionDate.toISOString().slice(0, 10) ?? 'none'}, Congr ess.gov=${newest}, lagDays=${lag}; rerunning sync`); await this.syncRecentBills(since, rows, true); } else if (!state?.lastSyncAt || Date.now() - state.lastSyncAt.getTime() >= 2 * 60 * 60_000) { await this.syncRecentBills(since, rows); } } private newestAction(rows: CongressBill[]): string | null { return rows.reduce<string | null>((latest, row) => { const date = row.latestAction?.actionDate; return date && (!latest || date > latest) ? date : latest; }, null); } private async fetchUpdatedBills(since: Date): Promise<CongressBill[]> { const rows: CongressBill[] = []; for (let offset = 0; ; offset += 250) { const data = await this.fetchSyncPage(`/bill/${CURRENT_CONGRESS}`, { sort: 'updateDate+desc', fromDateTime: since.toISOString().replace(/\.\d{3}Z$/, 'Z'), offset: String(offset), limit: '250', }); if (!Array.isArray(data?.bills)) throw new Error(`Bill update page unavailable at offset ${offset}`); rows.push(...data.bills); // Follow server pagination, not a fixed first-page cap or action-date ordering.

if (!data.pagination?.next) break;

if (!data.bills.length) throw new Error('Empty bill page with continuation'); } this.logger.log(`Congress.gov update window from ${since.toISOString()}: ${rows.length} bills, newestAction=${this.
newestAction(rows)}`);

return rows;

}

private syncListeners = new Set<() => void>();

registerSyncListener(listener: () => void) { this.syncListeners.add(listener); return () => this.syncListeners.delete (listener); } constructor( private prisma: PrismaService, private billHelper: BillHelper, private citizenSummary: CitizenSummaryService, ) {} get currentCongress() { return CURRENT_CONGRESS; } 169 / 316 nodejs_space/src/congress/congress.service.ts private get apiKey(): string { return process.env.CONGRESS_GOV_API_KEY || ''; } /** Public read-only access to the Congress.gov API for the redesign modules. */ async getJson(path: string, params: Record<string, string> = {}): Promise<any> { return this.fetchApi(path, params); } private async fetchSyncPage(path: string, params: Record<string, string>): Promise<any> { // Large Congress.gov pages sometimes exceed the ordinary interactive timeout.

// Retry transient failures once, without advancing the ingestion checkpoint.

for (let attempt = 0; attempt < 2; attempt++) {

const data = await this.fetchApi(path, params, 60000);

if (data) return data;

if (attempt === 0) await new Promise(resolve => setTimeout(resolve, 1000)); } return null; } private async fetchApi(path: string, params: Record<string, string> = {}, timeoutMs = 20000): Promise<any> { if (!this.apiKey || this.apiKey === 'PLACEHOLDER_NEEDS_USER_KEY') { this.logger.warn('CONGRESS_GOV_API_KEY not configured, skipping API call'); return null; } const url = new URL(`${API_BASE}${path}`); url.searchParams.set('api_key', this.apiKey); url.searchParams.set('format', 'json'); for (const [k, v] of Object.entries(params)) { url.searchParams.set(k, v); } try { const res = await fetch(url.toString(), { signal: AbortSignal.timeout(timeoutMs) }); if (!res.ok) { this.logger.warn(`Congress.gov API ${res.status}: ${path}`); return null; } return await res.json(); } catch (err) { this.logger.error(`Congress.gov API error: ${path}`, err); return null; } } async fetchRecentBills(billType: string, offset = 0, limit = 20): Promise<CongressBill[]> { const data = await this.fetchApi(`/bill/${CURRENT_CONGRESS}/${billType}`, { sort: 'updateDate+desc', offset: String(offset), limit: String(limit), }); if (!data?.bills) return []; return data.bills; } // Authoritative list of enacted laws for the current Congress (most recent first).

// Guarantees every new public law is captured regardless of update-date churn.

async fetchRecentLaws(offset = 0, limit = 50): Promise<CongressBill[]> { const data = await this.fetchApi(`/law/${CURRENT_CONGRESS}`, { offset: String(offset), limit: String(limit), }); if (!data?.bills) return []; return data.bills; } async fetchBillDetail(congress: number, billType: string, billNumber: number): Promise<any> { const data = await this.fetchApi(`/bill/${congress}/${billType}/${billNumber}`); return data?.bill || null; } async fetchBillActions(congress: number, billType: string, billNumber: number): Promise<any[]> { const actions: any[] = []; for (let offset = 0; ; offset += 250) { const data = await this.fetchSyncPage(`/bill/${congress}/${billType}/${billNumber}/actions`, { limit: '250', offset: String(offset), }); 170 / 316 nodejs_space/src/congress/congress.service.ts // An upstream failure is NOT an empty history or a successful checkpoint.

if (!Array.isArray(data?.actions)) throw new Error(`Actions unavailable for ${congress}-${billType}-${billNumber} `); actions.push(...data.actions); if (!data.pagination?.next) return actions; if (!data.actions.length) throw new Error('Empty action page with continuation'); } } async fetchBillSummaries(congress: number, billType: string, billNumber: number): Promise<any[]> { const data = await this.fetchApi(`/bill/${congress}/${billType}/${billNumber}/summaries`); return data?.summaries || []; } async fetchBillCosponsors(congress: number, billType: string, billNumber: number): Promise<number> { const data = await this.fetchApi(`/bill/${congress}/${billType}/${billNumber}/cosponsors`, { limit: '1', }); return data?.pagination?.count || 0; } /**

* Fetch the per-member result of a House roll-call vote from the Congress.gov API.
* Returns a normalized list, or null if unavailable.

*/

async fetchHouseVoteMembers(

congress: number,

session: number,

rollNumber: number,

): Promise<any[] | null> {

const data = await this.fetchApi(

`/house-vote/${congress}/${session}/${rollNumber}/members`,

);

const results = data?.houseRollCallVoteMemberVotes?.results;

if (!Array.isArray(results)) return null;

return results.map((r: any) => {

const first = (r.firstName || '').trim();

const last = (r.lastName || '').trim();

const name = [last, first].filter(Boolean).join(', ') || r.bioguideID || 'Unknown'; return { bioguideId: r.bioguideID || null, name, party: r.voteParty || '', state: r.voteState || '', position: r.voteCast || 'Not Voting', }; }); } /**

* Fetch the per-member result of a Senate roll-call vote from the official
* Senate.gov roll-call XML. No API key required. Returns null if unavailable.

*/

async fetchSenateVoteMembers(

congress: number,

session: number,

rollNumber: number,

): Promise<any[] | null> {

const roll5 = String(rollNumber).padStart(5, '0');

const url = `https://www.senate.gov/legislative/LIS/roll_call_votes/vote${congress}${session}/vote_${congress}_${se ssion}_${roll5}.xml`; try { const res = await fetch(url, { headers: { 'User-Agent': 'CongressTracker/1.0 (public roll-call viewer)' }, signal: AbortSignal.timeout(20000), }); if (!res.ok) { this.logger.warn(`Senate roll-call XML ${res.status}: ${url}`); return null; } const xml = await res.text(); const members = senateMembers(xml); return members.length ? members : null; } catch (err) { this.logger.error(`Senate roll-call fetch failed: ${url}`, err as any); return null; 171 / 316 nodejs_space/src/congress/congress.service.ts } } /**

* List all House roll-call votes for a session (lightweight: no per-member data).
* Returns [{ rollNumber, date, result }].

*/

async fetchHouseVoteList(congress: number, session: number): Promise<any[]> { const out: any[] = []; let offset = 0; const limit = 250; for (let guard = 0; guard < 20; guard++) { const data = await this.fetchApi(`/house-vote/${congress}/${session}`, { limit: String(limit), offset: String(offset), }); const votes = data?.houseRollCallVotes; if (!Array.isArray(votes) || votes.length === 0) break; for (const v of votes) { out.push({ rollNumber: v.rollCallNumber, date: v.startDate ? String(v.startDate).slice(0, 10) : null, result: v.result || null, }); } if (!data?.pagination?.next || votes.length < limit) break; offset += limit; } return out; } /**

* List all Senate roll-call votes for a session from the official vote menu XML.
* Returns { year, votes: [{ rollNumber, date }] }.

*/

async fetchSenateVoteMenu(

congress: number,

session: number,

): Promise<{ year: string | null; votes: any[] }> {

const url = `https://www.senate.gov/legislative/LIS/roll_call_lists/vote_menu_${congress}_${session}.xml`; try { const res = await fetch(url, { headers: { 'User-Agent': 'CongressTracker/1.0 (public roll-call viewer)' }, signal: AbortSignal.timeout(20000), }); if (!res.ok) { this.logger.warn(`Senate vote menu ${res.status}: ${url}`); return { year: null, votes: [] }; } const xml = await res.text(); return senateMenu(xml); } catch (err) { this.logger.error(`Senate vote menu fetch failed: ${url}`, err as any); return { year: null, votes: [] }; } } async upsertBillFromApi(apiBill: any): Promise<string | null> { try { const type = (apiBill.type || '').toLowerCase(); // Congress.gov list endpoints return `number` (and sometimes `congress`) // as strings; the Prisma schema requires Int, so coerce explicitly.

const num =

typeof apiBill.number === 'string'

? parseInt(apiBill.number, 10)

: apiBill.number;

const congress = apiBill.congress

? (typeof apiBill.congress === 'string'

? parseInt(apiBill.congress, 10)

: apiBill.congress)

: CURRENT_CONGRESS;

if (!type || !num || isNaN(num)) return null;

const key = this.billHelper.billKey(congress, type, num);

const sponsorInfo = this.extractSponsor(apiBill);

172 / 316

nodejs_space/src/congress/congress.service.ts

await this.prisma.bill.upsert({

where: { billKey: key },

create: {

billKey: key,

congress,

billType: type,

billNumber: num,

title: apiBill.title || 'Untitled',

sponsorName: sponsorInfo.name,

sponsorParty: sponsorInfo.party,

sponsorState: sponsorInfo.state,

sponsorDistrict: sponsorInfo.district,

introducedDate: apiBill.introducedDate ? new Date(apiBill.introducedDate) : null, latestActionDate: apiBill.latestAction?.actionDate ? new Date(apiBill.latestAction.actionDate) : null, latestActionText: apiBill.latestAction?.text || null, }, update: { title: apiBill.title || undefined, sponsorName: sponsorInfo.name || undefined, sponsorParty: sponsorInfo.party, sponsorState: sponsorInfo.state, sponsorDistrict: sponsorInfo.district, latestActionDate: apiBill.latestAction?.actionDate ? new Date(apiBill.latestAction.actionDate) : undefined, latestActionText: apiBill.latestAction?.text || undefined, }, }); return key; } catch (err) { this.logger.error(`Failed to upsert bill`, err); return null; } } private extractSponsor(apiBill: any): { name: string | null; party: string | null; state: string | null; district: number | null; } { const sponsors = apiBill.sponsors || []; if (sponsors.length === 0) { return { name: null, party: null, state: null, district: null }; } const sp = sponsors[0]; const prefix = sp.isByRequest === 'Y' ? '' : ''; let name: string | null = null; if (sp.firstName && sp.lastName) { const title = sp.party ? (sp.district !== undefined ? 'Rep.' : 'Sen.') : ''; name = `${title} ${sp.firstName} ${sp.lastName}`.trim(); } else if (sp.fullName) { name = sp.fullName; } return { name, party: sp.party || null, state: sp.state || null, district: sp.district ?? null, }; } async refreshBillDetail(billKey: string): Promise<any> { const bill = await this.prisma.bill.findUnique({ where: { billKey } }); if (!bill) return null; const detail = await this.fetchBillDetail(bill.congress, bill.billType, bill.billNumber); if (!detail) return bill; // Fetch actions const actions = await this.fetchBillActions(bill.congress, bill.billType, bill.billNumber); const actionsArray = actions.map((a: any) => ({ date: a.actionDate || null, text: a.text || '', 173 / 316 nodejs_space/src/congress/congress.service.ts chamber: a.actionCode ? a.sourceSystem?.code === 2 || a.sourceSystem?.name === 'House floor actions' ? 'house' : a.sourceSystem?.code === 0 || a.sourceSystem?.name === 'Senate' ? 'senate' : null : null, })).sort((a: any, b: any) => { if (!a.date || !b.date) return 0; return b.date.localeCompare(a.date); }); // Fetch summaries const summaries = await this.fetchBillSummaries(bill.congress, bill.billType, bill.billNumber); let summaryText: string | null = null; let summaryDate: Date | null = null; if (summaries.length > 0) { const latest = summaries[summaries.length - 1]; summaryText = this.billHelper.stripHtml(latest.text); summaryDate = latest.updateDate ? new Date(latest.updateDate) : null; } // Fetch cosponsor count const cosponsorCount = await this.fetchBillCosponsors(bill.congress, bill.billType, bill.billNumber); // Parse votes from actions const votes = this.parseVotesFromActions(actions, bill.congress, bill.billType); // Parse law info let lawNumber: string | null = bill.lawNumber; let lawDate: Date | null = bill.lawDate; if (detail.laws && detail.laws.length > 0) { const law = detail.laws[0]; lawNumber = law.number ? `Pub. L. ${law.number}` : lawNumber; } // Check actions for law signing date for (const a of actions) { if (a.text && (a.text.includes('Became Public Law') || a.text.includes('Signed by President'))) { lawDate = a.actionDate ? new Date(a.actionDate) : lawDate; break; } } // Sponsor from detail const sponsorInfo = this.extractSponsor(detail); const updated = await this.prisma.bill.update({ where: { billKey }, data: { title: detail.title || bill.title, sponsorName: sponsorInfo.name || bill.sponsorName, sponsorParty: sponsorInfo.party ?? bill.sponsorParty, sponsorState: sponsorInfo.state ?? bill.sponsorState, sponsorDistrict: sponsorInfo.district ?? bill.sponsorDistrict, introducedDate: detail.introducedDate ? new Date(detail.introducedDate) : bill.introducedDate, latestActionDate: detail.latestAction?.actionDate ? new Date(detail.latestAction.actionDate) : bill.latestActionDate, latestActionText: detail.latestAction?.text || bill.latestActionText, summaryText, summaryDate, cosponsorCount, lawNumber, lawDate, actionsJson: actionsArray as unknown as Prisma.InputJsonValue, votesJson: votes.length > 0 ? (votes as unknown as Prisma.InputJsonValue) : (bill.votesJson ?? Prisma.JsonNull) , detailFetchedAt: new Date(), }, }); const citizenSummary = await this.citizenSummary.ensureCitizenSummary(billKey); return { ...updated, citizenSummary }; } private parseVotesFromActions(actions: any[], congress: number, billType: string): any[] { 174 / 316 nodejs_space/src/congress/congress.service.ts const votes: any[] = []; for (const action of actions) { if (!action.recordedVotes || action.recordedVotes.length === 0) continue; for (const rv of action.recordedVotes) { const chamber = rv.chamber === 'House' ? 'house' : rv.chamber === 'Senate' ? 'senate' : null; votes.push({ chamber, congress: rv.congress || congress || null, session: rv.sessionNumber || null, rollNumber: rv.rollNumber || null, date: rv.date || action.actionDate || null, question: action.text || null, result: rv.result || null, yea: null, nay: null, present: null, notVoting: null, url: rv.url || null, }); } } return votes; } async processActionsForEvents(billKey: string): Promise<string[]> { const bill = await this.prisma.bill.findUnique({ where: { billKey } }); if (!bill || !bill.actionsJson) return []; const actions = bill.actionsJson as any[]; const newEvents: string[] = []; for (const action of actions) { if (!action.text || !action.date) continue; const text = action.text; const date = new Date(action.date); let eventType: string | null = null; let chamber: string | null = null; if ( text.includes('Passed House') || text.includes('Passed/agreed to in House') || text.includes('On passage Passed') && action.chamber === 'house' ) { eventType = 'passed_house'; chamber = 'house'; } else if ( text.includes('Passed Senate') || text.includes('Passed/agreed to in Senate') || text.includes('Resolution agreed to in Senate') ) { eventType = 'passed_senate'; chamber = 'senate'; } else if ( text.includes('Presented to President') || text.includes('Sent to President') ) { eventType = 'to_president'; chamber = null; } else if ( text.includes('Became Public Law') || text.includes('Signed by President') ) { eventType = 'became_law'; chamber = null; } if (eventType) { try { await this.prisma.billEvent.upsert({ where: { billId_eventType_actionDate: { billId: bill.id, eventType: eventType as any, actionDate: date, }, }, 175 / 316 nodejs_space/src/congress/congress.service.ts create: { billId: bill.id, eventType: eventType as any, chamber, actionDate: date, actionText: text, }, update: {}, }); newEvents.push(eventType); } catch (err) { // Concurrent instances can race Prisma's compound-key upsert. Only a // confirmed existing row is safe to ignore; all other failures retry.

if ((err as { code?: string }).code === 'P2002') {

const existing = await this.prisma.billEvent.findUnique({ where: { billId_eventType_actionDate: { billId: bill.id, eventType: eventType as any, actionDate: date }, } }); if (existing) continue; } this.logger.error(`Event persistence failed for ${billKey} (${(err as { code?: string }).code ?? 'unknown'})` ); throw err; } } } return newEvents; } // A bill is worth fetching full actions for (to detect passage/law events) when it // had floor/committee action recently, OR its latest action is already a passage/law // milestone. This bounds the expensive per-bill action calls to genuinely active bills.

private static readonly RECENT_ACTION_DAYS = 14;

private isRecentlyActive(apiBill: any): boolean {

const la = apiBill.latestAction || {};

const text: string = la.text || '';

if (

/Passed|agreed to in|Became Public Law|Presented to President|Sent to President|Signed by President/i.test( text, ) ) { return true; } const d = la.actionDate; if (!d) return false; const cutoff = new Date( Date.now() - CongressService.RECENT_ACTION_DAYS * 24 * 60 * 60 * 1000, ); const actionDate = new Date(d); return !isNaN(actionDate.getTime()) && actionDate >= cutoff; } // Fetch a bill's full action history, store it, and create passage/law events.

private async processBillActionsAndEvents(

key: string,

apiBill: any,

): Promise<number> {

const congress =

typeof apiBill.congress === 'string'

? parseInt(apiBill.congress, 10)

: apiBill.congress || CURRENT_CONGRESS;

const type = (apiBill.type || '').toLowerCase();

const num =

typeof apiBill.number === 'string'

? parseInt(apiBill.number, 10)

: apiBill.number;

if (!type || !num || isNaN(num)) return 0;

const actions = await this.fetchBillActions(congress, type, num); if (actions.length === 0) return 0; const actionsArray = actions.map((a: any) => ({ date: a.actionDate || null, text: a.text || '', chamber:

176 / 316

nodejs_space/src/congress/congress.service.ts

a.sourceSystem?.name === 'House floor actions'

? 'house'

: a.sourceSystem?.name === 'Senate'

? 'senate'

: null,

}));

// If this bill has become law, parse the public-law number and date from its // actions so it appears in the Laws tab (which filters on lawNumber) without // waiting for a user to open the bill detail.

let lawNumber: string | undefined;

let lawDate: Date | undefined;

for (const a of actions) {

const text: string = a.text || '';

const m = text.match(/Became Public Law No[:.\s]*([0-9]+-[0-9]+)/i); if (m) { lawNumber = `Pub. L. ${m[1]}`; lawDate = a.actionDate ? new Date(a.actionDate) : undefined; break; } } await this.prisma.bill.update({ where: { billKey: key }, data: { actionsJson: actionsArray as unknown as Prisma.InputJsonValue, ...(lawNumber ? { lawNumber } : {}), ...(lawDate ? { lawDate } : {}), }, }); const events = await this.processActionsForEvents(key); return events.length; } syncRecentBills(from?: Date, prefetched?: CongressBill[], force = false): Promise<{ synced: number; events: number }>  { if (this.syncInFlight) return this.syncInFlight; const task = this.performSync(from, prefetched, force).finally(() => { this.syncInFlight = undefined; }); this.syncInFlight = task; return task; } private async performSync(from?: Date, prefetched?: CongressBill[], force = false): Promise<{ synced: number; events:
 number }> {

if (!this.apiKey || this.apiKey === 'PLACEHOLDER_NEEDS_USER_KEY') throw new Error('CONGRESS_GOV_API_KEY not configu red'); const state = await this.prisma.syncState.findUnique({ where: { id: 'bills' } }); // Resume at the last SUCCESSFUL run, with overlap for delayed upstream updates.

const since = from ?? new Date((state?.lastSyncAt?.getTime() ?? Date.now() - 14 * 86400000) - 2 * 86400000); const rows = prefetched ?? await this.fetchUpdatedBills(since); const latest = await this.prisma.billEvent.findFirst({ orderBy: { actionDate: 'desc' } }); const newest = this.newestAction(rows); if (newest && (!latest || new Date(newest).getTime() - latest.actionDate.getTime() > 2 * 86400000)) { this.logger.error(`Bill feed stale before sync: dataThrough=${latest?.actionDate.toISOString().slice(0, 10) ?? 'n one'}, Congress.gov=${newest}; backfilling actions`); force = true; } const unique = new Map(rows.map(b => [this.billHelper.billKey(Number(b.congress || CURRENT_CONGRESS), String(b.type ).toLowerCase(), Number(b.number)), b])); const existing = await this.prisma.bill.findMany({ where: { billKey: { in: [...unique.keys()] } }, select: { billKey: true, latestActionDate: true, latestActionText: true, actionsJson: true, updatedAt: true } }); const byKey = new Map(existing.map(b => [b.billKey, b])); const limit = pLimit(6); let synced = 0, events = 0, failures = 0; try { await Promise.all([...unique].map(([key, apiBill]) => limit(async () => { try { const old = byKey.get(key); const unchanged = old && old.latestActionDate?.toISOString().slice(0, 10) === apiBill.latestAction?.actionDat e && old.latestActionText === apiBill.latestAction?.text; const substantive = this.isRecentlyActive(apiBill); const actionsMatch = Array.isArray(old?.actionsJson) && (old.actionsJson as any[]).some(a => a.date === apiBill.latestAction?.actionDate && a.text === apiBill.latestAction?.text); // Retry interrupted writes even when the list-row fingerprint already matches.

const committed = state?.lastSyncAt && old && old.updatedAt < state.lastSyncAt; if (!force && unchanged && committed && (!substantive || actionsMatch)) return; 177 / 316 nodejs_space/src/congress/congress.service.ts if (!await this.upsertBillFromApi(apiBill)) throw new Error('Bill persistence failed'); if (substantive) events += await this.processBillActionsAndEvents(key, apiBill); synced++; // Ingestion never waits on LLMs or optional per-bill detail hydration.

} catch {

failures++;

this.logger.error(`Bill sync failed for ${key}; continuing other bills and preserving retry checkpoint`); } }))); if (failures) throw new Error(`Bill sync incomplete: ${failures} failed bills; checkpoint unchanged`); // Only a fully completed run commits its writes. The two-day fetch overlap // still includes upstream changes made while this run was in progress.

const completedAt = new Date();

await this.prisma.syncState.upsert({

where: { id: 'bills' }, create: { id: 'bills', lastSyncAt: completedAt }, update: { lastSyncAt: completedAt }, }); this.logger.log(`Sync complete: ${synced} bills, ${events} events, newest upstream action ${newest}`); return { synced, events }; } finally { // Successful writes are visible even if a different bill failed.

for (const listener of this.syncListeners) { try { listener(); } catch { this.logger.warn('Feed invalidation fail ed'); } } } } } 