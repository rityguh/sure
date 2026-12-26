import { Controller } from "@hotwired/stimulus";

const MONTHS_PER_YEAR = 12;

// The insurer's premium table: one row per loan year, shown in place of the
// insurance rate when that type is chosen. Hidden means disabled, so the other
// types submit no rows and the recorded table is kept.
export default class extends Controller {
  static targets = [
    "type",
    "rate",
    "rateHint",
    "section",
    "rows",
    "row",
    "year",
    "amount",
    "template",
    "paste",
    "add",
    "total",
    "term",
  ];
  static values = {
    tableType: String,
    yearLabel: String,
    totalLabel: String,
    currency: String,
  };

  connect() {
    this.toggle();
  }

  toggle() {
    const table = this.typeTarget.value === this.tableTypeValue;
    this.sectionTarget.hidden = !table;
    this.rateTarget.hidden = table;
    this.rateHintTarget.hidden = table;
    for (const element of this.sectionTarget.querySelectorAll(
      "input, textarea, button",
    )) {
      element.disabled = !table;
    }
    this.#renumber();
  }

  add(event) {
    event.preventDefault();
    this.#append("").focus();
    this.#renumber();
  }

  remove(event) {
    event.preventDefault();
    // The form sits in a dialog that closes on a click outside its content.
    // Once the row is gone the button is outside it, so the click stops here.
    event.stopPropagation();
    event.target.closest("[data-loan-insurance-target='row']")?.remove();
    // The removed button had the focus.
    this.addTarget.focus();
    this.#renumber();
  }

  // Replaces the rows with the amounts pasted from the insurer's document, one
  // per line. A decimal comma is kept: the server reads it.
  fill(event) {
    event.preventDefault();
    const amounts = this.pasteTarget.value
      .replace(/[€$£]/g, "")
      .split(/[\s;]+/)
      .filter(Boolean);
    if (amounts.length === 0) return;

    this.rowsTarget.replaceChildren();
    for (const amount of amounts) this.#append(amount);
    this.pasteTarget.value = "";
    this.#renumber();
  }

  summarise() {
    const months = this.#term();
    const total = this.amountTargets.reduce((sum, input, index) => {
      const amount = Number(input.value.replace(",", ".")) || 0;
      const inYear = months
        ? Math.max(
            0,
            Math.min(MONTHS_PER_YEAR, months - index * MONTHS_PER_YEAR),
          )
        : MONTHS_PER_YEAR;
      return sum + amount * inYear;
    }, 0);

    this.totalTarget.textContent = `${this.totalLabelValue} ${new Intl.NumberFormat(
      undefined,
      { style: "currency", currency: this.currencyValue },
    ).format(total)}`;
  }

  #append(amount) {
    const row = this.templateTarget.content.firstElementChild.cloneNode(true);
    const input = row.querySelector("input");
    input.value = amount;
    input.disabled = false;
    for (const button of row.querySelectorAll("button"))
      button.disabled = false;
    this.rowsTarget.appendChild(row);
    return input;
  }

  #renumber() {
    this.yearTargets.forEach((label, index) => {
      label.textContent = this.yearLabelValue.replace("__year__", index + 1);
    });
    this.summarise();
  }

  #term() {
    return Number(
      this.element.querySelector(
        "input[name='account[accountable_attributes][term_months]']",
      )?.value,
    );
  }
}
