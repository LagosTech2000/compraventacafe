import { Controller } from "@hotwired/stimulus"

// «¿Qué café lleva?» (Fernando, 2026-11-18): only the invoices of the coffee
// state and warehouse chosen in the shipment form show (one of another is
// unmarked); shortcuts mark today's purchases, the ones since the last
// shipment of that coffee, all or none; and what it carries (these invoices
// and the lots marked below) shows against the local scale's gross pounds.
// In «Procesar café» (Fernando, 2026-11-22) `scope` is "coffee_conversion"
// and `stateField` "from_state"; after each sum it tells the lots' picker
// ("shipment-coffee:summed"), which puts the invoices' pounds in the gross
// that goes in. A shipment also lists finished processes, below the
// invoices (Fernando, 2026-11-22).
export default class extends Controller {
  static targets = ["item", "empty", "total", "percent", "processes", "shrink"]
  static values = { today: String, lastDepartures: Object, texts: Object,
                    scope: { type: String, default: "shipment" }, stateField: { type: String, default: "coffee_state" },
                    shrinkTolerance: Number }

  connect() {
    this.form = this.element.closest("form")
    this.onChange = (event) => {
      if (event.target.matches(`[name='${this.scopeValue}[${this.stateFieldValue}]'], [name='${this.scopeValue}[warehouse_id]']`)) this.filter()
      else this.sum()
    }
    this.form?.addEventListener("change", this.onChange)
    this.form?.addEventListener("input", this.onChange)
    // The local scale's net, as its preview computes it (weighing_calculator_controller.js).
    this.onWeighed = () => this.summing()
    this.form?.addEventListener("weighing-calculator:weighed", this.onWeighed)
    this.pounds = new Intl.NumberFormat("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.filter()
  }

  disconnect() {
    this.form?.removeEventListener("change", this.onChange)
    this.form?.removeEventListener("input", this.onChange)
    this.form?.removeEventListener("weighing-calculator:weighed", this.onWeighed)
  }

  current() {
    const states = [ ...(this.form?.querySelectorAll(`[name='${this.scopeValue}[${this.stateFieldValue}]']`) || []) ]
    const state = states.find((field) => field.type !== "radio" || field.checked)
    return { state: state?.value || "", warehouse: this.form?.querySelector(`[name='${this.scopeValue}[warehouse_id]']`)?.value || "" }
  }

  shown() {
    return this.itemTargets.filter((item) => !item.hidden)
  }

  filter() {
    const { state, warehouse } = this.current()
    this.itemTargets.forEach((item) => {
      const fits = item.dataset.coffeeState === state && item.dataset.warehouseId === warehouse
      item.hidden = !fits
      const box = this.box(item)
      if (!fits) box.checked = false
      box.disabled = !fits
    })
    // The finished processes (a shipment's, Fernando 2026-11-22) go in their own table.
    const processes = this.hasProcessesTarget ? this.processesTarget : null
    this.emptyTarget.hidden = this.shown().some((item) => !processes?.contains(item))
    if (processes) processes.hidden = !this.shown().some((item) => processes.contains(item))
    this.sum()
  }

  pick(event) {
    const shortcut = event.currentTarget.dataset.shortcut
    const { state, warehouse } = this.current()
    const last = this.lastDeparturesValue[`${state}|${warehouse}`]
    this.shown().forEach((item) => {
      let mark = shortcut === "all"
      if (shortcut === "today") mark = item.dataset.day === this.todayValue
      if (shortcut === "since_last") mark = !last || new Date(item.dataset.entered) > new Date(last)
      this.box(item).checked = mark
    })
    this.sum()
  }

  box(item) {
    return item.querySelector("input[type=checkbox]")
  }

  // Its % field goes with its box: sent only when marked.
  percentOf(item) {
    return item.querySelector("[data-shipment-coffee-target='percent']")
  }

  // What a marked invoice carries: its % of the invoice's pounds.
  share(item) {
    const field = this.percentOf(item)
    const percent = parseFloat(field?.value)
    if (!field || !(percent > 0)) return { gross: 0, net: 0 }
    return {
      gross: (parseFloat(item.dataset.invoiceGross) || 0) * percent / 100,
      net: (parseFloat(item.dataset.invoiceNet) || 0) * percent / 100
    }
  }

  // What the marked invoices carry, gross and net (the lots' picker adds
  // them to a process's gross).
  invoiceShares() {
    return this.shown().filter((item) => this.box(item).checked).map((item) => this.share(item))
      .reduce((total, share) => ({ gross: total.gross + share.gross, net: total.net + share.net }), { gross: 0, net: 0 })
  }

  // These invoices and the lots marked in the form, against the local scale.
  sum() {
    this.summing()
    this.dispatch("summed", { bubbles: true })
  }

  summing() {
    this.itemTargets.forEach((item) => {
      const field = this.percentOf(item)
      if (field) field.disabled = item.hidden || !this.box(item).checked
    })
    const marked = this.shown().filter((item) => this.box(item).checked)
    const lots = [ ...(this.form?.querySelectorAll("[data-batch-picker-target='item']") || []) ]
      .filter((item) => !item.hidden && item.querySelector("input[type=checkbox]")?.checked)
    const shares = marked.map((item) => this.share(item))
      .concat(lots.map((item) => ({ gross: parseFloat(item.dataset.gross) || 0, net: parseFloat(item.dataset.net) || 0 })))
    const gross = shares.reduce((total, share) => total + share.gross, 0)
    const net = shares.reduce((total, share) => total + share.net, 0)
    this.showShrink(gross, net)
    if (!(gross > 0)) {
      this.totalTarget.textContent = this.textsValue.nothing
      this.totalTarget.classList.remove("text-danger")
      return
    }
    let text = this.textsValue.carries.replace("%{gross}", this.pounds.format(gross)).replace("%{net}", this.pounds.format(net))
    const local = parseFloat(this.form?.querySelector(`[name='${this.scopeValue}[origin_gross_weight]']`)?.value)
    // With the shrink box (a shipment), the local scale is said there.
    if (local > 0 && !this.hasShrinkTarget) {
      const difference = Math.round((local - gross) * 100) / 100
      const percent = Math.round((difference * 10000) / gross) / 100
      const sign = (value) => (value > 0 ? "+" : value < 0 ? "−" : "")
      text += " " + this.textsValue.against
        .replace("%{gross}", `${sign(difference)}${this.pounds.format(Math.abs(difference))}`)
        .replace("%{percent}", `${sign(percent)}${this.pounds.format(Math.abs(percent))}`)
    }
    this.totalTarget.textContent = text
  }

  // Merma (Fernando, 2026-11-29: «si pongo el peso de las compras y la
  // báscula local, es la merma»): what it carries − the local scale, gross
  // and net, its % over the net it carries; red past the shrink tolerance.
  // Without the local scale, its weight is its lots': no shrink.
  showShrink(gross, net) {
    if (!this.hasShrinkTarget) return
    const field = this.form?.querySelector(`[name='${this.scopeValue}[origin_gross_weight]']`)
    const skipping = this.form?.querySelector(`[name='${this.scopeValue}[skip_origin]'][type=checkbox]`)?.checked
    const local = parseFloat(field?.value)
    const scale = this.form && this.application.getControllerForElementAndIdentifier(this.form, "weighing-calculator")
    const localNet = scale?.lastNet
    this.shrinkTarget.classList.remove("text-danger")
    if (skipping && gross > 0) {
      this.shrinkTarget.hidden = false
      this.shrinkTarget.textContent = this.textsValue.from_lots
      return
    }
    if (!(gross > 0) || !(local > 0) || field?.disabled) {
      this.shrinkTarget.hidden = true
      return
    }
    const shrinkGross = Math.round((gross - local) * 100) / 100
    const shrinkNet = localNet === null || localNet === undefined ? null : Math.round((net - localNet) * 100) / 100
    const percent = shrinkNet !== null && net > 0 ? Math.round((shrinkNet * 10000) / net) / 100 : null
    const text = (shrinkNet ?? shrinkGross) < 0 ? this.textsValue.gain : this.textsValue.shrink
    this.shrinkTarget.textContent = text
      .replace("%{gross}", this.pounds.format(Math.abs(shrinkGross)))
      .replace("%{net}", shrinkNet === null ? "—" : this.pounds.format(Math.abs(shrinkNet)))
      .replace("%{percent}", percent === null ? "—" : this.pounds.format(Math.abs(percent)))
    this.shrinkTarget.hidden = false
    if (this.shrinkToleranceValue > 0 && percent !== null && Math.abs(percent) > this.shrinkToleranceValue) this.shrinkTarget.classList.add("text-danger")
  }
}
