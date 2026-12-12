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
