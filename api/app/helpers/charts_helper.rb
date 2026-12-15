# frozen_string_literal: true

# Charts as SVG drawn on the server (docs/decisions.md "Analytics on the
# site"): no chart library, no JavaScript, the colours of the tokens or of
# the person's categories. Each has a text label and the numbers next to it
# (a legend, a table), so nothing is only in the picture.
module ChartsHelper
  HEX = /\A#\h{6}\z/

  # A ring of slices [{ value:, color: }] with a text in the middle.
  def donut_chart(slices, label:, center:, size: 200, stroke: 30)
    total = slices.sum { |s| s[:value].to_f }
    radius = (size - stroke) / 2.0
    length = 2 * Math::PI * radius
    offset = 0.0
    gap = slices.size > 1 ? 2.0 : 0.0
    arcs = slices.filter_map do |slice|
      share = total.positive? ? slice[:value].to_f / total * length : 0
      arc_offset = offset
      offset += share
      next if share <= 0

      color = slice[:color].to_s.match?(HEX) ? slice[:color] : "currentColor"
      visible = [ share - gap, 0.5 ].max
      tag.circle(cx: size / 2.0, cy: size / 2.0, r: radius, fill: "none", stroke: color, "stroke-width": stroke,
                 "stroke-dasharray": "#{visible.round(2)} #{(length - visible).round(2)}", "stroke-dashoffset": (-arc_offset).round(2))
    end
    tag.svg(viewBox: "0 0 #{size} #{size}", class: "h-auto w-full max-w-[220px]", role: "img", "aria-label": label) do
      safe_join([
        tag.circle(cx: size / 2.0, cy: size / 2.0, r: radius, fill: "none", class: "stroke-surface2", "stroke-width": stroke),
        tag.g(safe_join(arcs), transform: "rotate(-90 #{size / 2.0} #{size / 2.0})"),
        tag.text(center, x: size / 2.0, y: size / 2.0, "text-anchor": "middle", "dominant-baseline": "central",
                         class: "fill-text text-[15px] font-bold")
      ])
    end
  end

  # Months side by side, income and expense as two bars each, with the
  # values on a scale at the left. months: [{ period:, income:, expense: }].
  # width is the drawing's own: 640 for a computer, 360 for a phone (the page
  # draws both and shows one), so the text stays readable at either size.
  def bars_chart(months, label:, width: 640, **attrs)
    height = width < 500 ? 220 : 240
    left = 56
    bottom = 28
    top = 8
    plot = height - bottom - top
    max = nice_max(months.flat_map { |m| [ m[:income], m[:expense] ] }.max.to_f)
    step = (width - left).to_f / [ months.size, 1 ].max
    bar = [ step * 0.28, 28 ].min

    grid = (0..4).map do |i|
      value = max * i / 4
      y = top + plot - (plot * i / 4.0)
      safe_join([
        tag.line(x1: left, x2: width, y1: y, y2: y, class: "stroke-line", "stroke-width": 1),
        tag.text(short_money(value), x: left - 8, y: y, "text-anchor": "end", "dominant-baseline": "central", class: "fill-muted text-[11px]")
      ])
    end
    bars = months.each_with_index.map do |month, i|
      x = left + (step * i) + (step / 2)
      safe_join([
        bar_rect(x - bar - 1, month[:income], max, plot, top, bar, "fill-income", "#{month_name(month[:period], long: true)}: #{money(month[:income], sign: true)}"),
        bar_rect(x + 1, month[:expense], max, plot, top, bar, "fill-expense", "#{month_name(month[:period], long: true)}: #{money(-month[:expense])}"),
        tag.text(month_name(month[:period]), x: x, y: height - 8, "text-anchor": "middle", class: "fill-muted text-[12px]")
      ])
    end
    tag.svg(safe_join(grid + bars), viewBox: "0 0 #{width} #{height}", role: "img", "aria-label": label, **{ class: "h-auto w-full" }.merge(attrs))
  end

  # A dot or a bar in a category's colour (data: checked to be #rrggbb).
  def swatch_style(color)
    "background-color: #{color}" if color.to_s.match?(HEX)
  end

  # 1 250 000 → "1,3 млн", 48 000 → "48 тыс." (the scale's labels).
  def short_money(value)
    value = value.to_f
    if value >= 1_000_000
      t("site.charts.million", value: number_with_precision(value / 1_000_000, precision: 1, strip_insignificant_zeros: true, separator: decimal_mark))
    elsif value >= 1_000
      t("site.charts.thousand", value: (value / 1_000).round)
    else
      value.round.to_s
    end
  end

  private

  def bar_rect(x, value, max, plot, top, width, klass, title)
    h = max.positive? ? (value.to_f / max * plot) : 0
    h = [ h, 2 ].max if value.to_f.positive?
    tag.rect(x: x.round(2), y: (top + plot - h).round(2), width: width.round(2), height: h.round(2), rx: 3, class: klass) { tag.title(title) }
  end

  # The scale's top: the biggest value rounded up to 1, 2 or 5 × a power of ten.
  def nice_max(value)
    return 1 unless value.positive?

    magnitude = 10**Math.log10(value).floor
    [ 1, 2, 2.5, 5, 10 ].map { |f| f * magnitude }.find { |candidate| candidate >= value }
  end

  def decimal_mark
    I18n.locale == :en ? "." : ","
  end
end
