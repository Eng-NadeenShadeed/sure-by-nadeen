require "application_system_test_case"

class ZakatReviewsTest < ApplicationSystemTestCase
  test "analyzes dated savings, saves the estimate and renders Arabic on a narrow dark layout" do
    stub_request(:get, ZakatReview::MetalQuote::FEED_URL).to_timeout
    user = users(:family_admin)
    user.update!(locale: "en", preferences: user.preferences.to_h.merge("preview_features_enabled" => true))
    user.mark_release_seen!(Sure.version.to_release_tag)
    user.family.update!(currency: "USD", country: "US")
    date = Date.new(2024, 6, 1)
    opening = Date.new(2023, 5, 1)
    account = user.family.accounts.create!(name: "Hawl savings", owner: user, currency: "USD", balance: 15_000,
      accountable: Depository.new(subtype: "savings"), status: "active")
    account.entries.create!(date: opening, name: "Opening cash", amount: 0, currency: "USD", entryable: Valuation.new(kind: "opening_anchor"))
    account.entries.create!(date: opening + 1, name: "Old savings", amount: -12_000, currency: "USD", entryable: Transaction.new)
    account.entries.create!(date: date - 2, name: "Gift", amount: -3_000, currency: "USD", entryable: Transaction.new)
    account.balances.create!(date: date, currency: "USD", balance: 15_000, start_cash_balance: 15_000)
    later = user.family.accounts.create!(name: "Later savings", owner: user, currency: "USD", balance: 7_000,
      accountable: Depository.new, status: "active")
    later.balances.create!(date: date + 1, currency: "USD", balance: 7_000, start_cash_balance: 7_000)
    other = user.family.accounts.create!(name: "Other savings", owner: user, currency: "USD", balance: 90_000,
      accountable: Depository.new(subtype: "savings"), status: "active")
    other.balances.create!(date: date, currency: "USD", balance: 90_000, start_cash_balance: 90_000)
    ZakatReview::MetalQuote.stubs(:international_history).returns({})
    ExchangeRate.create!(from_currency: "XAU", to_currency: "USD", date: date, rate: "3110.34768")
    ExchangeRate.create!(from_currency: "XAG", to_currency: "USD", date: date, rate: "31.1034768")
    sign_in user
    visit root_path
    click_link I18n.t("zakat.title", locale: :en)
    assert_current_path zakat_reviews_path, wait: 45
    click_link I18n.t("zakat.start", locale: :en)
    assert_current_path new_zakat_review_path, wait: 45
    find("input[name=assessment_date]").set(date)
    assert_selector "[data-zakat-international-prices] bdi", text: "100 USD"
    assert_selector "#market_trigger"
    assert_selector "[data-zakat-international-prices] h2", text: I18n.t("zakat.local_prices.indicative", locale: :en)
    assert_no_selector "input[name='review[metal_quote]']", visible: :all
    find("#market_trigger").click
    find("[role=option][data-value=PS]").click
    assert_selector "turbo-frame#zakat_metal_prices[src*='market=PS']"
    find("#market_trigger").click
    find("[role=option][data-value=US]").click
    assert_selector "turbo-frame#zakat_metal_prices[src*='market=US']"
    find_button(I18n.t("zakat.journey.next", locale: :en)).send_keys(:space)
    assert_selector "html[dir=ltr] #zakat-assets-heading:focus"
    within "section[data-step=assets] [data-zakat-records-date='#{date.iso8601}']" do
      assert_no_text "Later savings"
      assert_text "Other savings"
      find("label", text: /Hawl savings.*15,000 USD/m).click
    end
    assert_button I18n.t("zakat.journey.assets.accept_savings", locale: :en)
    click_button I18n.t("zakat.journey.assets.edit_savings", locale: :en)
    within "section[data-step='account-#{account.id}']" do
      assert_empty find("input[data-zakat-kind]", visible: :all).value
    end
    click_button I18n.t("zakat.journey.back", locale: :en)
    click_button I18n.t("zakat.journey.assets.accept_savings", locale: :en)
    assert_selector "section[data-step=review] [data-recap-detail]", text: /Savings.*100%/i
    assert_no_selector "section[data-step='account-#{account.id}']"
    assert_selector "details[data-zakat-wizard-target=cashEvidence]"
    assert_no_button I18n.t("zakat.journey.evidence.title", locale: :en)
    click_button I18n.t("zakat.journey.review.analyze", locale: :en)
    assert_selector "#zakat-indicative-heading", text: I18n.t("zakat.local_prices.indicative_estimate", locale: :en), wait: 45
    assert_selector "[data-zakat-cash-planning-amount] bdi", text: "375 USD"
    assert_no_selector "[data-zakat-reference-total]"

    find("[data-zakat-wizard-target=analysis] button[data-open-manual-price=true]", match: :first).click
    assert_selector "details[data-zakat-quotes-target=manual][open]"
    assert_selector "#review_gold_price:focus"
    fill_in "review_gold_price", with: "100"
    click_button I18n.t("zakat.journey.next", locale: :en)
    click_button I18n.t("zakat.journey.review.analyze", locale: :en)
    within find("li", text: I18n.t("zakat.issues.quote_source_missing", locale: :en)) do
      click_button I18n.t("zakat.journey.check", locale: :en)
    end
    assert_selector "#review_quote_source:focus"
    fill_in "review_quote_source", with: "Dealer quote on June 1"
    find("label[for=review_quote_confirmed]", text: I18n.t("zakat.local_prices.quote_confirmed", locale: :en)).click
    click_button I18n.t("zakat.journey.next", locale: :en)
    find("details[data-zakat-wizard-target=cashEvidence] > summary").click
    click_button I18n.t("zakat.journey.evidence.title", locale: :en)
    fill_in "review_historical_source", with: "Dated dealer price series"
    fill_in "review_historical_ceiling", with: "100"
    find("#review_historical_start").set(opening)
    find("#review_historical_end").set(date)
    find("label", text: I18n.t("zakat.local_prices.historical_confirmed", locale: :en)).click
    find("section[data-step=evidence] details:has([data-controller=zakat-record]) > summary").click
    within "section[data-step=evidence] [data-controller=zakat-record]", match: :first do
      record_date = date - 5.days
      [ 90, 100 ].each do |price|
        find("[data-zakat-record-target=date]").set(record_date)
        find("[data-zakat-record-target=amount]").set(price)
        click_button I18n.t("zakat.journey.add_record", locale: :en)
      end
      raw_records = find("textarea[data-zakat-record-target=input]", visible: :all)
      assert_equal "#{record_date}, 100", raw_records.value
      click_button I18n.t("zakat.journey.history.remove", locale: :en)
      assert_equal "", raw_records.value
    end
    click_button I18n.t("zakat.journey.next", locale: :en)
    click_button I18n.t("zakat.journey.review.analyze", locale: :en)

    assert_selector "#hawl-heading", text: I18n.t("zakat.hawl.title", locale: :en), wait: 45
    within "section[aria-labelledby=hawl-heading]" do
      assert_selector "meter[aria-labelledby=hawl-total-mature][value='12000.0']"
      assert_selector "meter[aria-labelledby=hawl-total-pending][value='3000.0']"
      find("summary", text: /Hawl savings/i).click
      assert_text "Old savings"
      assert_text "Gift"
    end
    find("label", text: I18n.t("zakat.workspace.confirm_short", locale: :en)).click
    click_button I18n.t("zakat.calculate", locale: :en)
    assert_current_path %r{\A/zakat_reviews/[0-9a-f-]+\z}, wait: 45
    assert_selector "h2", text: I18n.t("zakat.coverage.subtotal", locale: :en), wait: 45
    review = ZakatReview.find_by!(user: user)
    assert_equal 300, review.snapshot.fetch("total").to_d
    assert_equal "cash", review.answers.dig("accounts", account.id, "kind")
    assert_equal "100", review.answers.dig("accounts", account.id, "share")
    Zakat::RefreshJob.perform_now(user)
    visit zakat_review_path(review)
    assert_selector "[data-zakat-refresh-status] time"
    assert_text I18n.t("zakat.refresh_status.needs_review", locale: :en)

    user.update!(locale: "ar")
    page.current_window.resize_to(410, 900)
    visit root_path
    within "nav[data-viewport-target='bottomNav']" do
      click_link I18n.t("zakat.title", locale: :ar)
    end
    assert_current_path zakat_reviews_path, wait: 45
    assert_selector "main dt", text: I18n.t("zakat.saved_estimate", locale: :ar)
    assert_selector "main dd bdi[dir=ltr]", text: "300 USD"
    assert evaluate_script("document.querySelector('main').scrollWidth <= document.querySelector('main').clientWidth")
    assert_selector "[data-zakat-refresh-status]", text: I18n.t("zakat.refresh_status.needs_review", locale: :ar)
    assert_selector "[data-zakat-refresh-status] svg[aria-hidden=true]"
    visit new_zakat_review_path(locale: :ar)
    find("input[name=assessment_date]").set(date)
    assert_selector "[data-zakat-international-prices] h2", text: I18n.t("zakat.local_prices.indicative", locale: :ar)
    assert evaluate_script("document.querySelector('[data-zakat-international-prices]').scrollWidth <= document.querySelector('[data-zakat-international-prices]').clientWidth")
    find_button(I18n.t("zakat.journey.next", locale: :ar)).send_keys(:space)
    assert_selector "html[dir=rtl] #zakat-assets-heading:focus"
    within "section[data-step=assets] [data-zakat-records-date='#{date.iso8601}']" do
      assert_text "Hawl savings"
      assert_no_text "Later savings"
      assert evaluate_script("document.querySelector('[data-zakat-records-date]').scrollWidth <= document.querySelector('[data-zakat-records-date]').clientWidth")
      find("label", text: /Hawl savings/).click
      find("label", text: /Other savings/).click
    end
    assert_text I18n.t("zakat.journey.assets.savings_suggestion", locale: :ar)
    click_button I18n.t("zakat.journey.assets.accept_savings", locale: :ar)
    assert_selector "html[dir=rtl] #zakat-review-heading:focus"
    assert_no_selector "section[data-step='account-#{other.id}']"
    click_button I18n.t("zakat.journey.back", locale: :ar)
    within "section[data-step=assets]" do
      find("label", text: /Other savings/).click
      find("label", text: /Hawl savings/).click
      find("label", text: I18n.t("zakat.metals", locale: :ar)).click
    end
    assert_no_button I18n.t("zakat.journey.assets.accept_savings", locale: :ar)
    click_button I18n.t("zakat.journey.next", locale: :ar)
    assert_selector "section[data-step='account-#{account.id}']"
    click_button I18n.t("zakat.journey.next", locale: :ar)
    assert_selector "section[data-step=metals]"
    assert_no_selector "section[data-step=metals] [data-zakat-record-target=date]"
    find("section[data-step=metals] details[data-metal-disposals] > summary").click
    within "section[data-step=metals] [data-controller=zakat-record]" do
      [ [ date, 4 ], [ date, 6 ], [ date.next_day, 8 ] ].each do |sold_on, weight|
        find("[data-zakat-record-target=date]").set(sold_on)
        find("[data-zakat-record-target=amount]").set(weight)
        click_button I18n.t("zakat.journey.add_disposal", locale: :ar)
      end
      raw_disposals = find("textarea[data-zakat-record-target=input]", visible: :all)
      assert_equal "#{date}, 4\n#{date}, 6\n#{date.next_day}, 8", raw_disposals.value
      within "[data-zakat-record-target=list] li:first-child" do
        click_button I18n.t("zakat.journey.history.remove", locale: :ar)
      end
      assert_equal "#{date}, 6\n#{date.next_day}, 8", raw_disposals.value
    end
    click_button I18n.t("zakat.journey.next", locale: :ar)
    assert_no_selector "details[data-zakat-wizard-target=cashEvidence]"
    assert_button I18n.t("zakat.journey.evidence.title", locale: :ar)

    visit zakat_review_path(review)
    page.execute_script("document.documentElement.dataset.theme = 'dark'")
    assert_selector "html[dir=rtl][data-theme=dark]"
    find("#zakat-hawl-details > summary").click
    assert_selector "#hawl-heading", text: I18n.t("zakat.hawl.title", locale: :ar)
    assert evaluate_script("document.querySelector('#hawl-heading').parentElement.scrollWidth <= document.querySelector('#hawl-heading').parentElement.clientWidth")
  end
end
