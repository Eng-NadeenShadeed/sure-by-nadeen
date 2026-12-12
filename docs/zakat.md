# Zakat in Sure

Enable **Settings → Preferences → Preview features**, then choose **Zakat** in the main navigation. Choose Arabic or English in the existing language selector. The report belongs to the signed-in person. A family member may see an account while owning only part of it.

## What the report calculates

Choose an assessment date. Sure lists the accounts and assets with ledger records on or before that date, with the latest recorded balance or valuation and its date if it is older. Choose the items you want to assess, then confirm each item's purpose and your ownership share where applicable. Record the facts for metal acquisitions and any capital history missing from Sure. For a metal sale or disposal, use the date and gross weight fields in the selected weight unit. The analysis calculates completed and pending Hawl. Confirm it before saving, or save the facts privately and complete them later.

New reviews ask for the valuation market, initially using the household's country when one is set. The Nisab uses the price a dealer in that market would pay the owner on the assessment date, excluding workmanship. Enter the dated quote and its source if Sure cannot supply it. A missing local quote leaves the review incomplete. [Jordanian Iftaa ruling 4327](https://www.aliftaa.jo/fatwa/4327/).

When a local gold quote is unavailable, Sure can display an approximate Nisab from [Standard Bullion](https://standardbullion.com/market-data) for today, a stored spot rate, or an exact-date observation from [Frankfurter](https://frankfurter.dev/). The review shows a preliminary zakat amount when the balances and Hawl evidence support one. It can fetch up to 355 days of international gold prices in one request. Each result applies to its quoted day, and gaps in the data can leave the amount unresolved. A saved estimate requires the local dealer quote and local pricing evidence. A troy ounce is 31.1034768 grams.

For a cash-only preview above the approximate Nisab, Sure can show a planning amount when the only unresolved fact is the Hawl. The figure is 2.5% of the selected balances on the assessment date, conditional on a completed Hawl. It stays separate from the amount due and is never saved as the estimate.

Saved local-price reviews retain their dated dealer prices. For Jordanian gold, the local quote provider uses the buying column in the [Al Lahham Jewelry bulletin](https://allahhamjewelry.com/#prices), which attributes the prices to the Jordanian Jewelers Syndicate. A proportional conversion records the purity used and whether the price was normalized.

Assessment-currency conversion uses a stored rate or [Frankfurter](https://frankfurter.dev/) dated on the assessment day or the latest available day within the previous five calendar days. The saved quote records that date and rate. Daily Hawl evidence in another currency requires an exact stored exchange rate for each day.

| Section | Treatment and source |
| --- | --- |
| Cash, bank savings, withdrawable brokerage cash and separately received income | Cash and qualifying gold count towards the equivalent of 85 g of fine gold. Apply 2.5% to the portion whose lunar year has completed. Independent new salary savings have their own hawl. [Gold and cash](https://aliftaa.jo/fatwa/4327/), [salary](https://aliftaa.jo/fatwa/3092/). |
| Physical gold and silver | Gross weight, purity, ownership share, and dated disposals determine remaining fine weight by acquisition. For example, 24 g at 18k contains 18 g fine gold. Cash and gold use the pooled gold Nisab. Silver uses its own continuous 600 g threshold. Confirm customary permissible personal jewellery as exempt. [Gold and cash](https://aliftaa.jo/fatwa/4327/), [jewellery](https://aliftaa.jo/fatwa/2280/), [silver](https://aliftaa.jo/photos/3c3f3203-3fbd-4f8d-bb40-a7b47d6a3161.pdf#page=123). |
| Personal, rental and operational assets | Personal and operational property, vehicles, and equipment are exempt under the stated purpose. Collected rent and business income are tracked in the cash where they remain. [Rent](https://aliftaa.jo/fatwa/1217/), [operational assets](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=3712). |
| Trade property, vehicles, inventory and qualifying securities | Confirm the original trading purpose and the dated sale value. The calculation uses actual commercial capital history and tests the trade Nisab at Hawl completion. Positions need dated purchase and holdings evidence and an identifiable common capital start. [Trade property](https://aliftaa.jo/fatwa/2975/), [trade Nisab](https://aliftaa.jo/research-fatwas/2974), [shares](https://www.aliftaa.jo/research-fatwas/663/). |
| Debts and receivables | Outstanding liabilities do not reduce the base. Confirmed repayments reduce the cash actually paid. Collectible trade receivables can use the proved capital Hawl. Deferred, doubtful, or disputed debts need individual review, including what may be due upon collection for earlier years. [Debts](https://aliftaa.jo/fatwa/255/), [trade receivables](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=3712). |

For a fully evidenced sale, the purchase amount limits the part of the receipt that carries the original capital date. Separately realized profit starts on receipt. Give the sale entry for a disposed trade asset, or use the recorded purchase-lot link for eligible securities. If the documented capital funds a replacement asset, identify the dated purchase debit and allocate it to the sale receipt. Mixed sources or an unverified split require review. [Trade profit](https://www.aliftaa.jo/fatwa/576/).

## How cash Hawl is reconstructed

- Sure replays posted cash from the starting balance through the assessment date. Incoming wages, gifts and rent use the posting date as the acquisition date unless the reviewer supplies an earlier evidenced date. Pending entries, future entries, excluded duplicates and split parents are filtered out. On the same date, ordinary cash receipts are applied before spends, the ledger keeps a deterministic order within each group, and valuations are reconciled at close. The analysis tracks daily closing balances. Records with date-only postings cannot establish intraday dips or the sequence of unrecorded events.
- An opening balance may contain several acquisition dates. Use the opening balance editor to add each known portion and date. Enter the account's full amount before applying the ownership share. Unallocated amounts retain an unknown date. To correct a date, choose the posted receipt from the account history and enter its acquisition date. Sure has no universal link from a refund to the funds it restores. Provider hints or bank descriptions flag possible refunds for review, and they need earlier acquisition evidence where applicable. Balance adjustments that the entries cannot explain remain unresolved.
- Genuine expenses reduce the remaining lots. When the source is known, use the spending editor to choose the expense and its source, then enter the amount from your share. The source can be a posted receipt or an opening portion shown in the account details. In the absence of evidence, Sure uses oldest-first allocation and asks for confirmation when it chooses among lots of different ages that would be partly depleted. Oldest-first is an accounting assumption.
- Interest, investment profits, repayments received, and reimbursements suggested by bank data need classification. Keep an excluded receipt in the ledger while excluding that lot from eligible savings. A repaid principal lot needs its earlier ownership date. Independent receipts and confirmed separately realized profit use their own receipt dates.
- For trading accounts, compare Sure’s closing cash with the dated brokerage statement and confirm that your share was owned and available to withdraw. The analysis includes cash outflows for purchases. It asks for acquisition evidence for cash received from trades, including sale proceeds or distributions, when the ledger alone cannot establish the date. Holdings, restricted cash, borrowed buying power and proceeds whose acquisition dates cannot be allocated require separate review.
- A confirmed transfer between included accounts with equal ownership shares carries the original lots forward, including partial amounts. Different posting dates count the funds once, keeping them with the source until both legs post. A separately posted fee consumes funds as an expense. A cross-currency pair needs a stored rate on the debit date that reconciles the amounts. Unmatched transfers, transfers to accounts outside the review and changes in beneficial ownership need review.
- The Hawl of each independent addition starts once that money is owned and the combined pool meets Nisab. A verified drop below Nisab restarts the period. The corresponding date in the next tabular Hijri year is the anniversary. If the target month has fewer days, Sure uses its last day. Near the anniversary, confirm that the displayed civil date agrees with the calendar you follow. The observed date may differ by a day. [Calendrical Calculations](https://emr.reingold.co/cc-paper.pdf).
- Historical Hawl in international-price reviews uses stored XAU observations on each applicable date or dated prices supplied by the reviewer in the reporting currency. A documented upper bound in that currency can prove the pool remained above Nisab. A below-threshold finding needs an exact dated price and confirmation that all relevant wealth is represented. Saved local-price reviews continue to use their dated dealer pricing rules. Scarce historical evidence can leave Hawl unresolved.

The report shows which assets are assessed, outside the scope, or awaiting review. Any verified subtotal is limited to the eligible amounts the evidence supports. Use pre-payment balances where payment and assessment fall on the same date.

## Historical changes and privacy

The report checks the reconstructed cash against native-currency cash balance history for bank and selected trading accounts and keeps the dated closing total for trade property. Linked accounts need a closing observation for the assessment date. For manually maintained accounts a prior closing observation can cover quiet days when the ledger shows no subsequent activity. A missing or failed account sync and any unexplained balance discrepancy require review.

Each saved estimate includes its inputs, rule version, original balances and total. New reviews use the existing local-price method (`jo-shafii-4`). Saved international-price reviews (`jo-shafii-5`) retain their original method and pricing evidence. A new country or reporting currency does not change saved quotes. If other dated evidence changes, the original estimate stays visible and the revised amount requires confirmation. Reopening a review rechecks access to included accounts and linked metals. Saved facts and acquisition records stay private and can prefill the next review.

## Source review

The app links to the Jordanian Iftaa Department's published rulings. The classical references below provide background for reviewing the existing method.

| Topic | Source trail |
| --- | --- |
| Debt | Iftaa ruling 255 cites al-Shirbini's *Mughni al-Muhtaj* and *I'anat al-Talibin* for the adopted position on an outstanding liability. A receivable has separate conditions. [Iftaa ruling 255](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=255). |
| Nisab | Al-Nawawi's *Al-Majmu'*, vol. 5, discusses the classical weights for gold and silver. Iftaa ruling 854 explains the department's modern conversion for gold in grams. [Classical gold and silver discussion](https://www.islamweb.net/amp/ar/library/content/14/3436/%D9%81%D8%B1%D8%B9-%D9%85%D8%B0%D8%A7%D9%87%D8%A8-%D8%A7%D9%84%D8%B9%D9%84%D9%85%D8%A7%D8%A1-%D9%81%D9%8A-%D9%86%D8%B5%D8%A7%D8%A8-%D8%A7%D9%84%D8%B0%D9%87%D8%A8-%D9%88%D8%A7%D9%84%D9%81%D8%B6%D8%A9) · [Iftaa ruling 854](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=854). |
| Jewellery | Al-Nawawi's *Al-Majmu'*, vol. 5, records the disagreement on permissible jewellery. Iftaa ruling 2280 explains the conditions on customary personal jewellery that Sure asks the user to confirm. [Classical jewellery discussion](https://islamweb.net/ar/library/content/14/3476/%D9%81%D8%B1%D8%B9-%D9%85%D8%B0%D8%A7%D9%87%D8%A8-%D8%A7%D9%84%D8%B9%D9%84%D9%85%D8%A7%D8%A1-%D9%81%D9%8A-%D8%B2%D9%83%D8%A7%D8%A9-%D8%A7%D9%84%D8%AD%D9%84%D9%8A-%D8%A7%D9%84%D9%85%D8%A8%D8%A7%D8%AD) · [Iftaa ruling 2280](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=2280). |
| Trade goods | Iftaa ruling 2974 cites *Mughni al-Muhtaj* on testing the trade Nisab at the end of Hawl. The dated entries and capital allocation are the evidence Sure uses to apply its documented scope. [Iftaa ruling 2974](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=2974). |
| Hawl | *Al-Majmu'*, vol. 5, discusses completing Hawl and maintaining the Nisab for gold and silver. Iftaa ruling 3092 discusses individual Hawls for savings and paying early on newer amounts. [Classical Hawl discussion](https://www.islamweb.net/ar/library/content/14/3260/%D9%84%D8%A7-%D8%AA%D8%AC%D8%A8-%D8%A7%D9%84%D8%B2%D9%83%D8%A7%D8%A9-%D9%81%D9%8A-%D8%A7%D9%84%D9%86%D8%B5%D8%A7%D8%A8-%D8%AD%D8%AA%D9%89-%D9%8A%D8%AD%D9%88%D9%84-%D8%B9%D9%84%D9%8A%D9%87-%D8%A7%D9%84%D8%AD%D9%88%D9%84) · [Iftaa ruling 3092](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=3092). |

The two silver references serve different purposes. The application links to the Iftaa publication that states the 600 g threshold directly. The Shafi‘i question-and-answer collection uses the same weight in an example about salary savings, including advance payment on newer amounts. Sure's estimate of the amount due follows the documented approach to completed Hawl. [Iftaa publication, PDF page 49](https://www.aliftaa.jo/photos/3fee077a-9e60-4e3c-8db9-c4e83032b564.pdf#page=49) · [Shafi‘i collection, PDF page 123](https://aliftaa.jo/photos/3c3f3203-3fbd-4f8d-bb40-a7b47d6a3161.pdf#page=123).

## Limits for this version

The report breaks down one assessment date by type of wealth. A monthly Zakat breakdown is outside the current report.

Unverified crypto, restricted pensions and trusts, long-term holdings without documented underlying zakatable assets, mixed-use and changing-purpose assets, disputed jewellery, and precious metals whose trading treatment cannot be established need review. Crops and livestock require their own data and calculation. A review does not calculate prior-year arrears or infer continuity across unidentified sale receipts, ownership changes, or settlements. [Pensions and payouts](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=3320).

## Five-minute demo

1. Enable preview features, choose Zakat in the main navigation, and select a historical date. Show why the price has a source and why Sure asks who owns each account.
2. Use illustrative dated data in a test account. With a price of $100 per gram and continuous Nisab verified, enter an old $12,000 deposit, a recent $2,000 salary deposit and a recent $1,000 gift. Analyze the savings and open the lot breakdown. The estimate is $300 on $12,000 of mature savings, with $3,000 still pending.
3. Move $4,000 between two included same-owner accounts and confirm the transfer. Once the balance history updates, the mature base remains $12,000. Enter a $1,000 expense from a mature lot, document the spending source or confirm oldest-first, and reassess. The revised estimate is $275. The original saved estimate remains available.
4. Switch to Arabic. Open the account details on a narrow screen. Explain why a rental building contributes zero while saved rent can contribute to Zakat.

## Share the Astra presentation dataset

On a teammate's configured Sure development instance, import [the Astra dataset](../db/seeds/zakat_demo.yml) into a local demo database. It creates a user with Zakat preview enabled, six bilingual accounts and assets owned by Astra, and three saved reports. The dataset includes illustrative ledger values and metal prices so the historical reports can be opened without a live quote provider.

Set `ZAKAT_DEMO_PASSWORD` to a local password of at least eight characters for the first import. Run the import from the repository root.

```sh
bin/rails demo_data:zakat
```

Sign in as `zakat-presentation-5fa083@example.test` with the password you chose. Open **Zakat → Saved estimates** to display the **June 15, 2025** report for **450 JOD**. The existing language selector switches between Arabic and English. The import prints the report paths for that database.

Running the import again reuses the matching accounts and reports. Each installation keeps its own password and database record IDs.
