module CompletionContractsHelper
  # A drawn signature (DrawnSignature) as an SVG, sharp at any size.
  def signature_svg(strokes, label:, css: "h-24 w-full")
    lines = strokes.map do |stroke|
      points = stroke.size == 1 ? stroke * 2 : stroke
      tag.polyline(points: points.map { it.join(",") }.join(" "))
    end
    tag.svg(safe_join(lines), viewBox: "0 0 #{DrawnSignature::WIDTH} #{DrawnSignature::HEIGHT}", class: css, role: "img", "aria-label": label,
            fill: "none", stroke: "currentColor", "stroke-width": 4, "stroke-linecap": "round", "stroke-linejoin": "round")
  end

  # "2 meses y 23 días" since a date.
  def elapsed_time(from, to = Date.current)
    months = (to.year * 12 + to.month) - (from.year * 12 + from.month)
    months -= 1 if from >> months > to
    days = (to - (from >> months)).to_i
    parts = { months:, days: }.reject { |_, count| count.zero? }.map { |unit, count| t("system_pauses.elapsed.#{unit}", count:) }
    parts.any? ? parts.to_sentence : t("system_pauses.elapsed.today")
  end

  # The contract's text, cleaned again (it was when saved: a second lock).
  def completion_contract_html(html)
    sanitize(html, tags: CompletionContractHtml::TAGS, attributes: CompletionContractHtml::ATTRIBUTES)
  end
end
