 import { XMLParser } from 'fast-xml-parser'; const parser = new XMLParser({ processEntities: false, parseTagValue: false, trimValues: true, isArray: (_name, path) => ['roll_call_vote.members.member', 'vote_summary.votes.vote'].includes(String(path)), }); export function senateMembers(xml: string): any[] { const members = parser.parse(xml)?.roll_call_vote?.members?.member ?? []; return members.map((m: any) => ({ bioguideId: m.lis_member_id || null, name: [m.last_name, m.first_name].filter(Boolean).join(', ') || m.member_full || 'Unknown', party: m.party || '', state: m.state || '', position: m.vote_cast || 'Not Voting', })); } // Mixed-content questions such as <question>On the Amendment<measure>…</measure></question> // parse as objects. The public API promises a string, including the measure's text.

function senateQuestion(value: unknown): string {

178 / 316

nodejs_space/src/congress/senate-xml.ts

if (typeof value === 'string') return value.trim();

if (Array.isArray(value)) return value.map(senateQuestion).filter(Boolean).join(' '); if (value && typeof value === 'object') { const node = value as Record<string, unknown>; return [senateQuestion(node['#text']), ...Object.entries(node) .filter(([key]) => key !== '#text' && !key.startsWith('@_')) .map(([, child]) => senateQuestion(child))].filter(Boolean).join(' '); } return ''; } export function senateMenu(xml: string): { year: string | null; votes: any[] } { const data = parser.parse(xml)?.vote_summary ?? {}; return { year: data.congress_year || null, votes: (data.votes?.vote ?? []).map((v: any) => ({ rollNumber: Number(v.vote_number), date: v.vote_date || null, result: v.result || '', question: senateQuestion(v.question) || 'Recorded vote', bill: v.issue || null, })).filter((v: any) => Number.isInteger(v.rollNumber) && v.rollNumber > 0) }; } 