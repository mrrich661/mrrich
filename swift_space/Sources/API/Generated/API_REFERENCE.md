 # Generated API client reference All methods live on `APIClient.shared` (Sources/API/Generated — regenerated from the backend; NEVER edit generated files by hand). Auth: `APIClient.shared.authToken = token` after login (persisted in the Keychain); requests attach `Authorization: Bearer` automatically.

| Method | HTTP | Path | Returns |
|---|---|---|---|
| `getAccount` | `GET` | `/api/account` | `AccountDto` |
| `updatePreferences` | `PATCH` | `/api/account/preferences` | `AccountDto` |
| `deleteAccount` | `DELETE` | `/api/auth/account` | `DeleteResponseDto` |
| `changePassword` | `POST` | `/api/auth/change-password` | `SuccessDto` |
| `forgotPassword` | `POST` | `/api/auth/forgot-password` | `SuccessDto` |
| `login` | `POST` | `/api/auth/login` | `AuthResponseDto` |
| `me` | `GET` | `/api/auth/me` | `MeResponseDto` |
| `resetPassword` | `POST` | `/api/auth/reset-password` | `SuccessDto` |
| `config` | `GET` | `/api/billing/config` | `BillingConfigDto` |
| `getBillDetail` | `GET` | `/api/bills/{billId}` | `BillDetailDto` |
| `getCitizenImpact` | `GET` | `/api/bills/{billId}/citizen-impact` | `CitizenImpactDto` |
| `getImpact` | `GET` | `/api/bills/{billId}/impact` | `BillImpactDto` |
| `brief` | `GET` | `/api/daily/brief` | `JSONValue` |
| `getFeed` | `GET` | `/api/feed` | `FeedResponseDto` |
| `spendingBills` | `GET` | `/api/fiscal/spending-bills` | `JSONValue` |
| `summary` | `GET` | `/api/fiscal/summary` | `JSONValue` |
| `getHistory` | `GET` | `/api/history` | `HistorySearchDto` |
| `eras` | `GET` | `/api/history/eras` | `[CivicEraDto]` |
| `landmark` | `GET` | `/api/history/landmark/{id}` | `CivicLawDto` |
| `law` | `GET` | `/api/history/law/{congress}/{type}/{number}` | `CivicLawDto` |
| `markets` | `GET` | `/api/history/markets` | `Void` |

13 / 316

swift_space/Sources/API/Generated/API_REFERENCE.md

| `onThisDay` | `GET` | `/api/history/on-this-day` | `CivicOnThisDayDto` |
| `searchHistory` | `GET` | `/api/history/search` | `HistorySearchDto` |
| `verify` | `POST` | `/api/iap/verify` | `VerifyResponseDto` |
| `digest` | `POST` | `/api/jobs/digest` | `DigestResultDto` |
| `sessionActivity` | `POST` | `/api/jobs/session-activity` | `SessionActivityJobDto` |
| `sync` | `POST` | `/api/jobs/sync` | `SyncResultDto` |
| `getLaws` | `GET` | `/api/laws` | `LawsResponseDto` |
| `getMembersByZip` | `GET` | `/api/members/by-zip` | `DelegationDto` |
| `ranking` | `GET` | `/api/members/ranking` | `JSONValue` |
| `search` | `GET` | `/api/members/search` | `[JSONValue]` |
| `profile` | `GET` | `/api/members/{bioguideId}` | `CivicProfileDto` |
| `createOrder` | `POST` | `/api/membership/order` | `OrderResponseDto` |
| `checkout` | `POST` | `/api/membership/order/{id}/checkout` | `CheckoutUrlDto` |
| `stats` | `GET` | `/api/newsletter/stats` | `NewsletterStatsDto` |
| `subscribe` | `POST` | `/api/newsletter/subscribe` | `SubscribeResponseDto` |
| `handle` | `GET` | `/api/payments/return` | `Void` |
| `upsertToken` | `PUT` | `/api/push/token` | `PushTokenResponseDto` |
| `getSaved` | `GET` | `/api/saved` | `SavedListResponseDto` |
| `saveBill` | `POST` | `/api/saved` | `SavedBillDto` |
| `unsaveBill` | `DELETE` | `/api/saved/{billId}` | `SuccessResponseDto` |
| `month` | `GET` | `/api/schedule/month` | `CivicMonthDto` |
| `getSessionReminder` | `GET` | `/api/schedule/reminder` | `SessionReminderDto` |
| `setSessionReminder` | `PUT` | `/api/schedule/reminder` | `SessionReminderDto` |
| `today` | `GET` | `/api/schedule/today` | `CivicTodayDto` |
| `searchBills` | `GET` | `/api/search` | `SearchResponseDto` |
| `getActivity` | `GET` | `/api/session-activity` | `SessionActivityDto` |
| `getAttendance` | `GET` | `/api/session-activity/{chamber}/attendance` | `AttendanceDto` |
| `signup` | `POST` | `/api/signup` | `AuthResponseDto` |
| `getTaxBreakdown` | `GET` | `/api/tax-breakdown` | `TaxBreakdownDto` |
| `getVoteExplorer` | `GET` | `/api/votes/explorer` | `VoteExplorerDto` |
| `getRollCall` | `GET` | `/api/votes/{chamber}/{congress}/{session}/{rollNumber}` | `RollCallDto` |
| `handle` | `POST` | `/api/webhooks/stripe` | `Void` |
| `status` | `GET` | `/api/webhooks/stripe/status` | `Void` |

## Models

- `AccountDto`
- `ActionDto`
- `AttendanceDto`
- `AttendanceMemberDto`
- `AuthResponseDto`
- `BillDetailDto`
- `BillImpactDto`
- `BillSummaryDto`
- `BillingConfigDto`
- `ChamberActivityDto`
- `ChangePasswordDto`
- `CheckoutUrlDto`
- `CitizenImpactDto`
- `CivicChamberTodayDto`
- `CivicDayDto`
- `CivicEraDto`
- `CivicGlossaryDto`
- `CivicLawDto`
- `CivicMonthDto`
- `CivicOnThisDayDto`
- `CivicProfileDto`
- `CivicTallyDto`
- `CivicTodayDto`
- `CreateOrderDto`
- `DelegationDto`
- `DelegationMemberDto`
- `DeleteResponseDto`
- `DigestResultDto`
- `FeedItemDto`
- `FeedResponseDto`
- `ForgotPasswordDto`
- `HistoryArchiveDto`
- `HistoryItemDto`
- `HistorySearchDto`
- `ImpactSectorDto`
- `LawItemDto`
- `LawsResponseDto`
- `LoginDto`
- `MeResponseDto`
- `MemberVoteDto`

14 / 316

swift_space/Sources/API/Generated/API_REFERENCE.md

- `NewsletterStatsDto`
- `OrderResponseDto`
- `PushTokenDto`
- `PushTokenResponseDto`
- `ResetPasswordDto`
- `RollCallDto`
- `SaveBillDto`
- `SavedBillDto`
- `SavedListResponseDto`
- `SearchResponseDto`
- `SessionActivityDto`
- `SessionActivityJobDto`
- `SessionReminderDto`
- `SignupDto`
- `SpendingBillDto`
- `SponsorDto`
- `SubscribeDto`
- `SubscribeResponseDto`
- `SuccessDto`
- `SuccessResponseDto`
- `SyncResultDto`
- `TaxBreakdownDto`
- `TaxCategoryDto`
- `UpdatePreferencesDto`
- `UserDto`
- `VerifyResponseDto`
- `VerifyTransactionDto`
- `VoteDto`
- `VoteExplorerDto`
- `VoteExplorerEntryDto`

