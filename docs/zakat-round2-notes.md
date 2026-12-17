# Zakat follow-up round

## Check saved estimates in the background

- **Problem.** A historical edit was detected only when the user opened a saved estimate. Time could also pass without a prompt to review an upcoming Hawl.
- **Decision.** `Zakat::RefreshJob` runs daily at 09:30 UTC and after a successful account sync. The job and the saved report page use the same comparison at the original assessment date. The job rechecks account access and records only the check time, status, and earliest known pending Hawl date. A reached date calls for a review by the user. The original inputs and estimate remain the record of the earlier assessment.
- **Trade-off.** A refresh replays the existing report for each saved estimate of an affected user. There is a short Redis coalescing window per user across account syncs. A sync that commits during a running check can queue a new check. If a user has lost access to any included account, the job skips that report. A comparison reflects dated evidence and uses the original pricing evidence for a saved local estimate.

## Store dated metal quotes before users need them

- **Problem.** A cache miss could make the price step wait for a provider, and the existing cache expired quickly even during an outage.
- **Decision.** `Zakat::MetalQuotesRefreshJob` checks the existing providers daily at 09:00 UTC. Exchange rates and dated spot fallback quotes use `ExchangeRate`. Source observations retain publication date, provider, market, and price basis separately because one currency pair and day can have several distinct quotes. The price endpoint and report preview prefer stored quotes, with the existing short network fallback if the required date or currency is unavailable. The form displays older prices with their dates as references. Local pricing retains the signed quote and the existing checks for date, currency, market, and freshness.
- **Trade-off.** The scheduled fetch is a once-daily observation. Self-hosted instances retain the bounded request fallback for fresh or historical data the job does not have. Stale prices remain visible as context, and the user can still supply documented local evidence for the assessment date.

## Make the check visible

- **Problem.** The saved list gave no indication of when an estimate was last checked.
- **Decision.** The list and report display a localized status and check date when a background check has completed. Opening the report continues to show the live comparison and the existing confirmation flow for changes.
- **Trade-off.** The short status reflects the most recent completed background check. Users can open a report for its detailed evidence and the provisional revision.

## Trace one review through Sure

| User action | Code and data |
| --- | --- |
| Opens the form and chooses a date and assets | [Rails routes](../config/routes.rb#L493) direct requests to `ZakatReviewsController`. [The form](../app/views/zakat_reviews/_form.html.erb) renders the steps, [Stimulus](../app/javascript/controllers/zakat_wizard_controller.js) handles navigation, and a [Turbo frame](../app/views/zakat_reviews/_journey_prices.html.erb) loads prices. [DatedAssets](../app/models/zakat_review/dated_assets.rb) reads Sure's balances and valuations for the choices. |
| Analyzes the review | [Submission](../app/models/zakat_review/submission.rb) resolves the price and builds a [Report](../app/models/zakat_review/report.rb). The report checks account access and uses dated balances, exchange rates and the selected evidence. [HawlHistory](../app/models/zakat_review/hawl_history.rb) prepares the ledger history for [Hawl](../app/models/zakat_review/hawl.rb). [Calculation](../app/models/zakat_review/calculation.rb) computes the estimated amount from the assessed values. |
| Confirms or later reopens an estimate | The [review row](../db/schema.rb#L3185) keeps the owner's inputs and confirmed snapshot as JSONB alongside the date, currency and method version. [Submission](../app/models/zakat_review/submission.rb#L23) checks that the calculation being saved is the one the user reviewed. [RefreshJob](../app/jobs/zakat/refresh_job.rb#L60) updates check metadata, and [ZakatReview](../app/models/zakat_review.rb#L113) rechecks access to the underlying accounts. |
| Needs a metal price | The [schedule](../config/schedule.yml#L113) queues a Sidekiq job that stores dated source observations in [PostgreSQL](../db/schema.rb#L3175). [MetalQuote](../app/models/zakat_review/metal_quote.rb#L18) reads stored prices first. A stored quote can still need a live currency conversion when a dated rate is missing. |

In a cash-only review, the gold price and missing source actions open the existing manual-price disclosure and focus the relevant input. A general date edit still takes the user to the date step heading.

For a first review, select one unshared account recorded as savings with a balance on the assessment date. The asset picker offers cash treatment and asks whether the existing 100% ownership default held throughout the period. Accepting those details goes straight to the review. Editing opens the account step. The browser uses the same form fields and Rails validation on either path, and the review still requires its own confirmation before saving.

## Follow-up verification

| Item | Verdict | Evidence and outcome |
| --- | --- | --- |
| A1 · Submission | Confirmed | The [controller](../app/controllers/zakat_reviews_controller.rb#L56) combined request handling, quote resolution, repeatable-read analysis and conditional saves. [Submission](../app/models/zakat_review/submission.rb#L14) now owns the latter three. The controller keeps authorization, permitted inputs, errors and rendering. |
| A2 · Method versions | Confirmed | The report compared version strings for legacy calculation and international revisions. [ZakatReview](../app/models/zakat_review.rb#L9) now maps all five stored versions to capabilities. New reviews still select the local method and historical versions retain their original behavior. |
| A3 · Metal quote storage | Confirmed | Scheduled ingestion had its own provider handling and writes inside the quote class. [StorageRefresh](../app/models/zakat_review/metal_quote/storage_refresh.rb#L7) owns that work, and [MetalQuote](../app/models/zakat_review/metal_quote.rb#L110) keeps the entry point. Signing, quote application and price calculation keep their existing behavior. |
| A4 · Redis coalescing | Partial | The [token](../app/jobs/zakat/refresh_job.rb#L7) deduplicates jobs while queued. Releasing it at the start lets a later sync trigger another check. A token-checked release prevents an expired job from removing its replacement's reservation. The [timestamp guard](../app/models/zakat_review.rb#L82) prevents stale writes. Kept the mechanism and documented its role. |
| A5 · Request fallback | Partial | The [price endpoint](../app/controllers/zakat_reviews_controller.rb#L27) and [submission](../app/models/zakat_review/submission.rb#L40) already check stored evidence before fallbacks. The separate [benchmark](../app/models/zakat_review/metal_quote.rb#L48), called by tests, bypassed persisted wholesale quotes. It now prefers a complete, fresh stored observation. The same test verifies that background storage can serve it without another HTTP request. |
| A6 · Sync lookup | Partial | After a [completed account sync](../app/models/account/syncer.rb#L21), the [job](../app/jobs/zakat/refresh_job.rb#L14) filters saved reviews by family users and matches accounts or linked metals in `answers`. The local demo had five reviews among two owners, with at most three per owner. A read-only `EXPLAIN ANALYZE` with a sample account ID used the family and review owner indexes before applying the JSONB filter. Kept the current indexes because production volumes were unavailable. |
| B1 · Saved list | Confirmed | The [list](../app/views/zakat_reviews/index.html.erb#L10) now shows the persisted `snapshot["total"]`, the next Hawl date and the check status. Missing values use a dash and a recorded zero remains visible. Drafts and reports with revoked account access hide the amount and Hawl date. Scoped amounts retain their verified-subtotal label. |
| B2 · Check status | Confirmed | The [status partial](../app/views/zakat_reviews/_refresh_status.html.erb#L3) now uses a labeled DS badge with a decorative icon in both the list and the report. The date remains readable as text and has a `time` element. |
| B3 · Price basis | Partial | The form already identified the international estimate as preliminary and documented the local-price requirement. It now labels the amounts “Indicative estimate” and “Saved estimate” and explains why a new local-price estimate can differ. |
| B4 · Cash planning | Partial | The [report](../app/models/zakat_review/report.rb#L107) offers this figure only when the sole issue is unknown Hawl, the selected cash meets the gold threshold, and every other category has zero owned value. The form now labels it as planning only. The calculation is unchanged. |
| B5 · Monthly breakdown | Confirmed | The [breakdown](../app/views/zakat_reviews/_breakdown.html.erb#L5) shows the matured base and estimate by type of wealth for one assessment date, with price and Nisab details in a disclosure. The [limits](zakat.md#limits-for-this-version) now record that there is no monthly Zakat view. |
| B6 · Wizard | Confirmed | The [form](../app/views/zakat_reviews/_form.html.erb#L30) uses 12 `journey_*` partials across the flow and already limits some steps by asset and evidence. The walkthrough below identifies where the UX could ask for less at once. The flow remains unchanged. |
| B7 · Keyboard and direction | Partial | The form already uses labels, native buttons, `aria-current` for the stage, and [focus on the next heading](../app/javascript/controllers/zakat_wizard_controller.js#L241). On a narrow Arabic screen, the initial table put the check status outside the visible area. The saved list now groups the details under each review and puts the status on its own line on narrow screens. The system test drives Next from the keyboard in both directions. The changed templates use logical spacing and alignment. |
| C1 · README | Confirmed | The [README](../README.md#hackathon-round-two) records the problems, decisions, trade-offs and known limits. |
| C2 · Round notes | Confirmed | This record adds the verification, outcomes and remaining limits to the design notes and keeps the demo instructions. |

### When requests can use the network

- The quote frame reads fresh local dealer observations first. For today's date and a supported market, an empty result can trigger the dealer request. Historical dealer prices are shown as dated references. If there is no local gold quote, the frame tries international observations and stored spot rates before filling missing metals from the current wholesale feed or exact-date spot rates.
- Submitting verifies the signed quote or tries a stored dealer quote when the user supplied neither a token nor a gold price. The latter disables the live dealer lookup. Applying a stored or entered quote can still fetch FX when a valid stored conversion is missing. A preview without local gold can use the international path and request one historical series for missing dates. Stored series entries take precedence in the report. Opening a saved report uses its retained quote evidence.
- The dealer and wholesale requests use a 2-second connection timeout and a 3-second request timeout. Frankfurter spot, FX and history calls use 3-second timeouts and zero retries. Those limits apply per call. A quote request may need more than one provider call.

### Wizard walkthrough

| Stage | What the user sees | Conditional fields and sections |
| --- | --- | --- |
| Data | Assessment date, the household's report currency, valuation market, date-matched prices, dated account and asset choices, and purpose and ownership share for selected assets. | A manual quote asks for date, currency, unit, price, purity, source, and confirmation when needed. Brokerage, trade and receivable fields cover cash availability, holdings treatment, purchase or capital dates, funding links, valuation and collectibility. The metals step asks for weight, unit, purity, purpose, ownership, acquisition and disposals only if selected. Cash-history questions concern opening lots, acquisition corrections, expense allocation and receipt classification. |
| Review | A recap of date and selected assets, Analyze, issues and relevant correction links, Hawl and coverage, confirmation, and save or save facts. | Extra records cover unresolved transfers, historical pricing source and market/currency, a price ceiling with dates or dated records, and confirmations for oldest-first spending, the calendar and completeness of cash records. Indicative and cash planning figures appear only when their evidence supports them. |
| Result | The amount or verified subtotal, coverage and asset breakdown, Hawl detail and source evidence. | A changed report adds the saved and provisional comparison. A draft displays its saved-facts state. |

A possible simplification is to keep date, assets, purpose and share as the main path, then surface the existing evidence editors from the review issues that need them. Keep any required confirmation at the point where the relevant evidence is shown.

### Validation

- Baseline on `eb25de614` with PostgreSQL and Redis. The 85 focused tests passed with 792 assertions. The existing Zakat system scenario passed with 34 assertions before the list and copy changes.
- Final validation. The 86 tests covering Zakat models, controller, jobs, schedule and account sync passed with 831 assertions. The Chrome system scenario passed with 39 assertions, including keyboard navigation in English and Arabic, the saved list at 410 px, and the narrow Arabic report in dark mode.
- Repository-wide RuboCop, ERB lint and Biome passed. The Ruby and ERB files changed after those runs also passed a focused recheck.

## Round two demo

**Submission deadline** Thursday, December 17, 2026 at 3:00 p.m. Palestine time.

Before presenting, open the local ILS demo report in Arabic, with Zakat enabled under Preview Features. For a live replay, use a demo copy that still has the ₪1,125 baseline and check that the Sidekiq worker is running. Keep the report from the manual rehearsal on `eb25de614` open so you can show the result directly if the sync takes too long.

1. **Show the saved report (30 seconds).** Open **الزكاة → التقديرات المحفوظة** and point to **آخر فحص** and its status. Open the report and point to the assessment date. «من هون بقدر أشوف إمتى التطبيق آخر مرة فحص التقدير، وإذا في إشي بده مراجعة.»
2. **Show the backdated edit (60 seconds).** In the baseline demo copy, add a ₪100 expense dated before the assessment in the included cash account used for the rehearsal. Wait for the account sync and background check to complete, then reopen the report. If using the verified after-state, point out the recorded expense and open the report directly.
3. **Compare the two amounts (45 seconds).** Under **ما الذي تغيّر؟**, show **المحفوظ** at ₪1,125.00 and **المحدَّث (بانتظار التأكيد)** at ₪1,122.50. Point to **راجع التقدير المحدَّث** and leave the revision pending. «لما أضفت مصروف قديم بـ١٠٠ شيكل، ظلّ التقدير المحفوظ ١٬١٢٥. التقدير المحدّث صار ١٬١٢٢٫٥٠، وبضلّه بانتظار تأكيدي.»
4. **Switch to English and show the price step (30 seconds).** Show **Last checked** on the same report. Open the price step of a new review and point out the date and source of an available international reference price. «الأسعار بتنحفظ بالخلفية عشان تكون جاهزة لما أفتح مراجعة جديدة.»
5. **Trace the code (45 seconds).** The Arabic and English label comes from the [shared status partial](../app/views/zakat_reviews/_refresh_status.html.erb). A successful [account sync](../app/models/account/syncer.rb) and the [daily schedule](../config/schedule.yml) trigger the [review job](../app/jobs/zakat/refresh_job.rb). It uses the saved assessment date and records the check status through [the review model](../app/models/zakat_review.rb). The separate [metal quotes job](../app/jobs/zakat/metal_quotes_refresh_job.rb) stores dated prices through [the metal quote model](../app/models/zakat_review/metal_quote.rb).

**Previous demo rehearsal.** The 85 focused tests passed. The automated browser run stopped during navigation, and the ₪100 expense scenario was then verified manually on `eb25de614`.
