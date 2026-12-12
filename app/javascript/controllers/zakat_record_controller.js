import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["tools", "date", "amount", "input", "count", "list", "row"];
  static values = { count: String, allowSameDate: Boolean };

  connect() {
    this.toolsTarget.hidden = false;
    this.refresh();
  }

  add() {
    const date = this.dateTarget.value;
    const amount = this.amountTarget.value;
    if (!date || !this.dateTarget.reportValidity()) {
      this.dateTarget.focus();
      return;
    }
    if (amount === "" || !this.amountTarget.reportValidity()) {
      this.amountTarget.focus();
      return;
    }

    const lines = this.allowSameDateValue
      ? this.lines
      : this.lines.filter((line) => line.split(",")[0].trim() !== date);
    this.write([...lines, `${date}, ${amount}`]);
    this.dateTarget.value = "";
    this.amountTarget.value = "";
    this.dateTarget.focus();
  }

  remove({ currentTarget }) {
    const index = Number(currentTarget.dataset.recordIndex);
    this.write(this.lines.filter((_, position) => position !== index));
    this.dateTarget.focus();
  }

  write(lines) {
    this.inputTarget.value = lines.join("\n");
    this.inputTarget.dispatchEvent(new Event("input", { bubbles: true }));
  }

  refresh() {
    const lines = this.lines;
    this.countTarget.textContent = this.countValue.replace(
      "__total__",
      lines.length,
    );
    this.listTarget.replaceChildren(
      ...lines.map((line, index) => {
        const row = this.rowTarget.content.cloneNode(true);
        const label = row.querySelector("[data-record-label]");
        const parts = line.split(",").map((part) => part.trim());
        label.textContent = parts.length === 2 ? parts.join(" · ") : line;
        label.id = `${this.inputTarget.id}-record-${index}`;
        const button = row.querySelector("button");
        button.dataset.recordIndex = index;
        button.setAttribute("aria-describedby", label.id);
        return row;
      }),
    );
  }

  get lines() {
    return this.inputTarget.value.split(/\r?\n/).filter((line) => line.trim());
  }
}
