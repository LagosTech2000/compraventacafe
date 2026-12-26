import { Controller } from "@hotwired/stimulus"

// Where someone signs with a finger, a pen or the mouse. The strokes go in
// the hidden field as points of a WIDTH × HEIGHT box (DrawnSignature), the
// same on any screen; turning the phone keeps what is drawn. The button
// waits until there is something that looks like a signature.
const WIDTH = 600
const HEIGHT = 200
const MIN_POINTS = 8
const MIN_EXTENT = 40
const MAX_POINTS = 6000

export default class extends Controller {
  static targets = ["canvas", "input", "submit", "hint"]

  connect() {
    this.strokes = []
    this.resizer = new ResizeObserver(() => this.draw())
    this.resizer.observe(this.canvasTarget)
    this.changed()
  }

  disconnect() {
    this.resizer?.disconnect()
  }

  start(event) {
    if (this.stroke || (event.pointerType === "mouse" && event.button !== 0)) return

    event.preventDefault()
    this.canvasTarget.setPointerCapture(event.pointerId)
    this.pointer = event.pointerId
    this.stroke = [this.point(event)]
    this.strokes.push(this.stroke)
    this.draw()
  }

  move(event) {
    if (!this.stroke || event.pointerId !== this.pointer || this.count() >= MAX_POINTS) return

    event.preventDefault()
    const events = event.getCoalescedEvents?.() || []
    ;(events.length ? events : [event]).forEach((each) => {
      const [x, y] = this.point(each)
      const [lastX, lastY] = this.stroke[this.stroke.length - 1]
      if (Math.hypot(x - lastX, y - lastY) >= 2) this.stroke.push([x, y])
    })
    this.draw()
  }

  end(event) {
    if (event.pointerId !== this.pointer) return

    this.stroke = null
    this.pointer = null
    this.changed()
  }

  clear() {
    this.strokes = []
    this.stroke = null
    this.draw()
    this.changed()
  }

  changed() {
    const points = this.strokes.flat()
    const extent = (axis) => Math.max(...points.map((p) => p[axis])) - Math.min(...points.map((p) => p[axis]))
    const ready = points.length >= MIN_POINTS && Math.max(extent(0), extent(1)) >= MIN_EXTENT
    this.inputTarget.value = ready ? JSON.stringify(this.strokes) : ""
    if (this.hasSubmitTarget) this.submitTarget.disabled = !ready
    if (this.hasHintTarget) this.hintTarget.hidden = points.length > 0
  }

  count() {
    return this.strokes.reduce((total, stroke) => total + stroke.length, 0)
  }

  point(event) {
    const box = this.canvasTarget.getBoundingClientRect()
    const within = (value, max) => Math.min(max, Math.max(0, Math.round(value)))
    return [within(((event.clientX - box.left) / box.width) * WIDTH, WIDTH), within(((event.clientY - box.top) / box.height) * HEIGHT, HEIGHT)]
  }

  draw() {
    const { clientWidth, clientHeight } = this.canvasTarget
    if (!clientWidth) return

    const ratio = window.devicePixelRatio || 1
    this.canvasTarget.width = Math.round(clientWidth * ratio)
    this.canvasTarget.height = Math.round(clientHeight * ratio)
    const context = this.canvasTarget.getContext("2d")
    context.scale(this.canvasTarget.width / WIDTH, this.canvasTarget.height / HEIGHT)
    context.lineWidth = 4
    context.lineCap = context.lineJoin = "round"
    context.strokeStyle = "#14213d"
    this.strokes.forEach((stroke) => {
      context.beginPath()
      context.moveTo(...stroke[0])
      stroke.forEach((point) => context.lineTo(...point))
      context.stroke()
    })
  }
}
