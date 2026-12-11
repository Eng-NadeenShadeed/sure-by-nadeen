import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "date",
    "market",
    "frame",
    "manual",
    "manualMarket",
    "manualDate",
    "manualValue",
  ];
  static values = { url: String, marketCurrencies: Object };

  dateChanged() {
    if (
      this.hasManualDateTarget &&
      this.manualDateTarget.value !== this.dateTarget.value
    ) {
      this.manualDateTarget.value = this.dateTarget.value;
      for (const input of this.manualValueTargets) input.value = "";
    }
    this.clearConfirmation();
    this.load();
  }

  marketChanged() {
    const previousMarket = this.manualMarketTarget.value;
    const market = this.marketTarget.value;
    this.manualMarketTarget.value = market;
    for (const input of this.manualValueTargets) input.value = "";
    const historicalMarket = this.element.querySelector(
      '[name="review[historical_market]"]',
    );
    const historicalConfirmation = this.element.querySelector(
      'input[type="checkbox"][name="review[historical_local_confirmed]"]',
    );
    if (
      !historicalConfirmation.checked &&
      historicalMarket.value === previousMarket
    ) {
      historicalMarket.value = market;
    }
    historicalConfirmation.checked = false;
    const currency = this.marketCurrenciesValue[market];
    if (currency) {
      this.manualTarget.querySelector('[name="review[quote_currency]"]').value =
        currency;
    }
    this.clearConfirmation();
    this.load();
  }

  load() {
    const market = this.marketTarget.value;
    const date = this.dateTarget.value;
    this.frameTarget.hidden = !date;
    this.frameTarget
      .querySelector('input[name="review[metal_quote]"]')
      ?.remove();
    if (this.frameTarget.hidden) {
      this.frameTarget.removeAttribute("src");
      return;
    }
    const url = new URL(this.urlValue, window.location.origin);
    url.searchParams.set("market", market);
    url.searchParams.set("date", date);
    this.frameTarget.src = url.toString();
  }

  clearConfirmation() {
    for (const input of this.manualTarget.querySelectorAll(
      'input[type="checkbox"]',
    )) {
      input.checked = false;
    }
  }
}
