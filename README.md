[![Ask DeepWiki](https://img.shields.io/badge/Ask-DeepWiki-blue)](https://deepwiki.com/we-promise/sure)
[![View performance data on Skylight](https://badges.skylight.io/typical/s6PEZSKwcklL.svg)](https://oss.skylight.io/app/applications/s6PEZSKwcklL)
[![Dosu](https://raw.githubusercontent.com/dosu-ai/assets/main/dosu-badge.svg)](https://app.dosu.dev/a72bdcfd-15f5-4edc-bd85-ea0daa6c3adc/ask)
[![Pipelock Security Scan](https://github.com/we-promise/sure/actions/workflows/pipelock.yml/badge.svg)](https://github.com/we-promise/sure/actions/workflows/pipelock.yml)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/we-promise/sure/main/docs/screenshots/dashboard-dark.webp">
  <img alt="The Sure dashboard in two columns (cashflow, net worth, spending and outflows) beside the AI assistant answering a question about savings" src="https://raw.githubusercontent.com/we-promise/sure/main/docs/screenshots/dashboard-light.webp">
</picture>

<p align="center">
  <!-- Keep these links. Translations will automatically update with the README. -->
  <a href="https://readme-i18n.com/de/we-promise/sure">Deutsch</a> | 
  <a href="https://readme-i18n.com/es/we-promise/sure">Español</a> | 
  <a href="https://readme-i18n.com/fr/we-promise/sure">Français</a> | 
  <a href="https://readme-i18n.com/ja/we-promise/sure">日本語</a> | 
  <a href="https://readme-i18n.com/ko/we-promise/sure">한국어</a> | 
  <a href="https://readme-i18n.com/pt/we-promise/sure">Português</a> | 
  <a href="https://readme-i18n.com/ru/we-promise/sure">Русский</a> | 
  <a href="https://readme-i18n.com/zh/we-promise/sure">中文</a>
</p>

# Sure: The personal finance app for everyone

<b>Get
involved: [Discord](https://discord.gg/36ZGBsxYEK) • [Website](https://sure.am) • [Issues](https://github.com/we-promise/sure/issues)</b>

> [!IMPORTANT]
> This repository is a community fork of the now-abandoned Maybe Finance project. <br />
> Learn more in their [final release](https://github.com/maybe-finance/maybe/releases/tag/v0.6.0) doc.

## Hackathon round two

This fork adds a guided Zakat review to Sure. Users select an assessment date and accounts, review what Sure can establish from their records, and confirm an estimate. Hawl is the lunar year used to assess how long eligible wealth has been held. Nisab is the minimum threshold used in that assessment. To open Zakat, enable **Settings → Preferences → Preview features** and select **Zakat** in the navigation. The review works in Arabic and English. [User guide and demo](docs/zakat.md)

### What we built as a team

- Built the guided review around Sure’s existing accounts, dated balances, transactions and transfers. The account picker shows the date of the last available record and asks the user to confirm the account’s purpose and their ownership share.
- Built a Ruby engine that follows cash lots through deposits, spending and qualifying internal transfers to assess Hawl. Added evidence-based paths for physical metals, brokerage cash, qualifying trading positions, property and receivables. Cases such as unverified crypto or holdings without enough evidence are flagged for review.
- Added guided metal pricing, bilingual screens, and private drafts and saved estimates. Each saved estimate records its inputs, original result and method version. Added the reusable Astra dataset for a demo with dated ledger and price data. [Team baseline](https://github.com/Eng-NadeenShadeed/sure-by-nadeen/tree/da5d67807) · [Method and coverage](docs/zakat.md) · [Astra demo dataset](db/seeds/zakat_demo.yml)

### What I changed in the individual follow-up

| Problem | Decision | Trade-off |
| --- | --- | --- |
| A backdated edit could go unnoticed until the user opened a saved estimate. | A daily job and successful account syncs trigger a check at the original assessment date. The job writes the check status, timestamp and next known Hawl date. A changed estimate is shown for review before confirmation. | Replaying the dated ledger takes background work per saved review. Redis groups pending checks for the same user. |
| A missing price could make the form wait for a provider. | A daily job stores dated metal prices with their market, source and price basis. The price flow tries applicable stored quotes first. New saved estimates use dated local dealer evidence. | A missing observation or exchange rate can still trigger a live request with per-call timeouts. International estimates are labeled indicative, and the conditional cash figure is labeled for planning. |
| One controller handled form parsing, pricing, analysis and persistence. | `Submission` coordinates the review and confirmation, `StorageRefresh` handles background price storage, and a shared method capability map keeps earlier saved versions interpretable. | Compatibility requires keeping multiple pricing paths covered by tests. |
| Policy values and source references were embedded in Ruby, and report comparison and FX lookup were part of larger classes. | Move the existing rate, Nisab values and source references into a versioned policy file. Extract the report revision digest and dated FX lookup into focused objects. | The five saved method identifiers still use their original compatibility paths. Future policy changes need a separate version and regression cases for earlier estimates. |
| Account sync looked up related reviews by searching JSONB answers. | Write indexed account and metal answer rows alongside the original documents for new reviews. The sync lookup uses those indexes for new reviews and JSONB for earlier ones. | New saves write both representations in one transaction. The application still supports two lookup paths. |
| The saved list gave little context, and status was hard to scan. | Show the saved amount, next known Hawl date and a labeled status badge with the last check time. Format the list for narrow Arabic and English layouts. | The badge reflects the latest completed background check. A missing fact can leave the next date unknown. |
| The first savings review asked users to classify an account Sure already identified. | For one unshared savings account with a balance on the assessment date, offer cash treatment and ask the user to confirm 100% ownership throughout the period. Acceptance goes straight to review, and editing opens the account form. | Shared accounts, older balances and mixed selections use the detailed flow. |
| Missing prices and dated evidence took extra navigation or manual formatting. | In cash-only reviews, open the manual price section and focus the missing price or source field. Use date and amount or weight fields for dated records, including metal disposals. | Users still provide evidence that Sure’s ledger cannot establish. |

Indicative estimates and cash planning figures give users something to review when the evidence supports a partial answer. Saving an estimate still requires dated local price evidence and the user's confirmation.

### Architecture and tools

- **Rails, Hotwire and the Sure design system.** [The controller](app/controllers/zakat_reviews_controller.rb) handles the request. [Submission](app/models/zakat_review/submission.rb) prepares the report and checks that the user confirms the version they reviewed. [Report](app/models/zakat_review/report.rb), [Hawl](app/models/zakat_review/hawl.rb) and [Calculation](app/models/zakat_review/calculation.rb) assess the ledger and calculate the amount. ERB and ViewComponent render the form, Turbo updates the result, and Stimulus handles navigation and focus.
- **PostgreSQL, Sidekiq and Redis.** PostgreSQL stores the ledger, dated metal observations and the saved review’s inputs and result as JSONB. The [Sidekiq schedule](config/schedule.yml) runs the price and review jobs. Redis coalesces pending review checks. The report rechecks access to the selected accounts before using their data. [Data model](db/schema.rb) · [Design and verification notes](docs/zakat-round2-notes.md)
- **Policy and storage.** The [versioned policy file](config/zakat/policies.yml) contains the existing rate, thresholds and source references. Ruby applies those values to the dated ledger and confirmed evidence. [AnswerStorage](app/models/zakat_review/answer_storage.rb) writes the account and metal rows for new saves while preserving the original JSONB inputs and saved `snapshot`. The migration adds the tables and indexes without backfilling historical reviews. [Migration](db/migrate/20261217102300_create_structured_zakat_review_answers.rb)
- **Price sources.** The Jordanian dealer feed supplies local gold buying evidence for supported dates. Standard Bullion supplies international wholesale reference prices. Stored spot rates and Frankfurter supply dated spot or exchange-rate data where applicable. The form collects a dated dealer quote and its source when the user needs to provide one. [Pricing details](docs/zakat.md#what-the-report-calculates)

### AI tools and development workflow

- **Codex** assisted the follow-up with tracing cross-file behavior, reproducing browser issues, making scoped edits, and running Git, Rails, Minitest, Chrome and lint checks. For the savings change, the workflow was to trace the account type and dated balance from PostgreSQL to the form, identify the redundant step, reuse the existing fields, and compare the saved result before and after.
- **Claude** provided a second review of possible UX and documentation improvements during the follow-up. Its suggestions were treated as questions to verify against the code and tests. The [team baseline](https://github.com/Eng-NadeenShadeed/sure-by-nadeen/tree/da5d67807) records the original feature and team changes.
- **Sure’s built-in Assistant** belongs to the existing platform. It routes chat through [RubyLLM](docs/llm-guides/ai-pipeline.md), can call [account, transaction, holding and reporting tools](app/models/assistant/function/), and supports [external assistants through MCP](docs/hosting/mcp.md). The Zakat review uses Sure’s records and deterministic Ruby rules. Price refresh runs daily. Saved-review checks run daily and after eligible syncs. Both use the same Ruby code paths described above.

### What I verified

- **Savings path.** The shortcut reached review in one fewer screen and saved the same $300 in the existing dated-savings scenario. The detailed path remained available, and the browser test covered a mixed savings-and-metals selection.
- **Saved estimate after a historical edit.** In a local rehearsal, a backdated ₪100 expense left the saved estimate at ₪1,125 and showed ₪1,122.50 for confirmation.
- **Focused code checks.** On `2cb331d1e`, 88 Zakat and account-sync tests passed with 825 assertions. The Chrome journey passed with 64 assertions across English desktop and Arabic mobile. The 27 focused storage and controller tests passed again during the local Docker update, with 470 assertions. [System test](test/system/zakat_reviews_test.rb) · [How to replay the demo](docs/zakat-round2-notes.md#round-two-demo)
- **Local save and Docker upgrade.** A new cash review saved through the Arabic UI with a final total that matched the database and one indexed account answer row. That review used a labeled test quote. After migrating the Docker database, the Arabic UI displayed the original saved amount for all five existing reviews. Their saved inputs and snapshots matched the pre-migration database records.

### Known limits and future work

- **Legacy compatibility and large classes.** Five `jo-shafii-*` identifiers still have compatibility paths. Further changes to `Hawl`, `Report` or `MetalQuote` need characterization tests for the cases being extracted.
- **Extend structured queries as needed.** New account and metal answers are indexed. Historical answers and some evidence still use JSONB. Expand the relational data when a specific query or validation needs it.
- **Review the source trail.** The implemented method cites Jordan’s General Iftaa Department. The guide includes classical references for background. Review the attributions and adopted rulings with a qualified scholar before changing a policy. [Source review](docs/zakat.md#source-review)
- **Reduce manual entry in mixed reviews.** Use confirmed prior answers and dated ledger records to prefill more fields. Group unresolved ownership, pricing and history questions on one review screen. Compare completion time and wrong assumptions with first-time users in Arabic and English.
- **Support the four Sunni schools.** Add reviewed Hanafi, Maliki and Hanbali methods alongside the current Shafi‘i method. Version each policy with its sources, expected test cases and review status. Preserve the method attached to earlier saved estimates. The current implementation follows the documented decisions based on Jordan’s General Iftaa Department. [Source review](docs/zakat.md#source-review)
- **Improve price availability.** Measure how often missing quotes or currency conversion cause live requests. Preload the rates that cause recurring delays, and track whether scheduled imports are producing usable dated prices.
- **Explore ongoing planning.** The current report covers one assessment date. A monthly view, Hawl reminders and payment tracking would need their own evidence, privacy and user-confirmation design.
- **Evaluate an AI explanation tool.** A future read-only tool could explain which accounts and prices supported an existing result and identify the next missing fact. Keep calculation in Ruby, show dated evidence, and require user confirmation for every saved estimate.

## Backstory

The [Maybe Finance](https://github.com/maybe-finance/maybe) (archived/abandoned repo) team spent most of 2021–2022 building a full-featured personal finance and wealth management app. It even included an “Ask an Advisor” feature that connected users with a real CFP/CFA — all included with your subscription.

The business end of things didn't work out, and so they stopped developing the app in mid-2023.

After spending nearly $1 million on development (employees, contractors, data providers, infra, etc.), the team open-sourced the app. Their goal was to let users self-host it for free — and eventually launch a hosted version for a small fee.

They actually did launch that hosted version … briefly.

That also didn’t work out — at least not as a sustainable B2C business — so now here we are: hosting a community-maintained fork to keep the codebase alive and see where this can go next.

Join us!

## Hosting Sure

Sure is a fully working personal finance app that can be [self hosted with Docker](docs/hosting/docker.md).
Sure can be accessed from a browser, the macOS desktop app, the mobile app, API
clients, and LLM agents. See [Sure Clients](docs/clients.md) for an overview.

## Forking and Attribution

This repo is a community fork of the archived Maybe Finance repo.
You’re free to fork it under the AGPLv3 license — but we’d love it if you stuck around and contributed here instead.

To stay compliant and avoid trademark issues:

- Be sure to include the original [AGPLv3 license](https://github.com/maybe-finance/maybe/blob/main/LICENSE) and clearly state in your README that your fork is based on Maybe Finance but is **not affiliated with or endorsed by** Maybe Finance Inc.
- "Maybe" is a trademark of Maybe Finance Inc. and therefore, use of it is NOT allowed in forked repositories (or the logo)

## Performance Issues

With data-heavy apps, inevitably, there are performance issues. We've set up a public dashboard showing the problematic requests seen on the demo site, along with the stacktraces to help debug them.

[https://www.skylight.io/app/applications/s6PEZSKwcklL/recent/6h/endpoints](https://oss.skylight.io/app/applications/s6PEZSKwcklL/recent/6h/endpoints)

Any contributions that help improve performance are very much welcome.

## Local Development Setup

**If you are trying to _self-host_ the app, [read this guide to get started](docs/hosting/docker.md).**

The instructions below are for developers to get started with contributing to the app.

### Requirements

- See `.ruby-version` file for required Ruby version
- PostgreSQL >9.3 (latest stable version recommended)
- Redis > 5.4 (latest stable version recommended)

### Getting Started
```sh
cd sure
cp .env.local.example .env.local
bin/setup
bin/dev

# Optionally, load demo data
rake demo_data:default
```

Visit http://localhost:3000 to view the app.

If you loaded the optional demo data, log in with these credentials:

- Email: `user@example.com`
- Password: `Password1!`

For further instructions, see guides below.

### Setup Guides

- [Mac dev setup](https://github.com/we-promise/sure/wiki/Mac-Dev-Setup-Guide)
- [Linux dev setup](https://github.com/we-promise/sure/wiki/Linux-Dev-Setup-Guide)
- [Windows dev setup](https://github.com/we-promise/sure/wiki/Windows-Dev-Setup-Guide)
- Dev containers - visit [this guide](https://code.visualstudio.com/docs/devcontainers/containers)

### One-click Install

Render expects each button target branch to have a `render.yaml` at the repository root. The branch-ready Blueprint files live in `branches/<branch-name>/render.yaml` in a separate repo and can be copied to each corresponding branch root.

| Option | What it deploys | `latest` | `stable` |
| --- | --- | --- | --- |
| **Sure - No AI** | Sure web, Sidekiq worker, Render Postgres, and Render Key Value. AI tokens are intentionally blank. | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-no-ai-latest) | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-no-ai) |
| **Sure - Simple AI** | Sure with OpenAI-backed AI settings, pgvector-ready Postgres, Sidekiq, and Render Key Value. Render prompts for the OpenAI token. | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-simple-ai-latest) | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-simple-ai) |
| **Sure - External AI** | Sure with external assistant settings plus AlphaClaw, which manages the OpenClaw gateway on Render. | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-external-ai-latest) | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-external-ai) |

[![Run on PikaPods](https://www.pikapods.com/static/run-button.svg)](https://www.pikapods.com/pods?run=sure)

[![Deploy on Hostim](https://hostim.dev/img/deploy-button.svg)](https://console.hostim.dev/dashboard?preview=1&modal=1&template=sure)

## License and Trademarks

Maybe and Sure are both distributed under
an [AGPLv3 license](https://github.com/we-promise/sure/blob/main/LICENSE).
- "Maybe" is a trademark of Maybe Finance, Inc.
- "Sure" is not, and refers to this community fork.
