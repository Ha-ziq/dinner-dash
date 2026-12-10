module UiHelper
  # Outline icons drawn on a 24x24 grid (most paths come from Heroicons, MIT license).
  ICON_PATHS = {
    search: "m21 21-5.197-5.197m0 0A7.5 7.5 0 1 0 5.196 5.196a7.5 7.5 0 0 0 10.607 10.607Z",
    bag: "M15.75 10.5V6a3.75 3.75 0 1 0-7.5 0v4.5m11.356-1.993 1.263 12c.07.665-.45 1.243-1.119 1.243H4.25a1.125 " \
         "1.125 0 0 1-1.12-1.243l1.264-12A1.125 1.125 0 0 1 5.513 7.5h12.974c.576 0 1.059.435 1.119 1.007Z",
    chevron_down: "m19.5 8.25-7.5 7.5-7.5-7.5",
    chevron_left: "M15.75 19.5 8.25 12l7.5-7.5",
    chevron_right: "m8.25 4.5 7.5 7.5-7.5 7.5",
    arrow_left: "M10.5 19.5 3 12m0 0 7.5-7.5M3 12h18",
    arrow_up_right: "m4.5 19.5 15-15m0 0H8.25m11.25 0v11.25",
    close: "M6 18 18 6M6 6l12 12",
    plus: "M12 4.5v15m7.5-7.5h-15",
    minus: "M19.5 12h-15",
    bars: "M3.75 6.75h16.5M3.75 12h16.5m-16.5 5.25h16.5",
    check_circle: "M9 12.75 11.25 15 15 9.75M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z",
    alert_circle: "M12 9v3.75m9-.75a9 9 0 1 1-18 0 9 9 0 0 1 18 0Zm-9 3.75h.008v.008H12v-.008Z",
    user: "M17.982 18.725A7.488 7.488 0 0 0 12 15.75a7.488 7.488 0 0 0-5.982 2.975m11.963 0a9 9 0 1 0-11.963 " \
          "0m11.963 0A8.966 8.966 0 0 1 12 21a8.966 8.966 0 0 1-5.982-2.275M15 9.75a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z",
    logout: "M15 4.5H7.5A1.5 1.5 0 0 0 6 6v12a1.5 1.5 0 0 0 1.5 1.5H15M12 12h9m-3-3 3 3-3 3",
    dashboard: "M3.75 6A2.25 2.25 0 0 1 6 3.75h2.25A2.25 2.25 0 0 1 10.5 6v2.25a2.25 2.25 0 0 1-2.25 2.25H6a2.25 " \
               "2.25 0 0 1-2.25-2.25V6ZM3.75 15.75A2.25 2.25 0 0 1 6 13.5h2.25a2.25 2.25 0 0 1 2.25 2.25V18a2.25 " \
               "2.25 0 0 1-2.25 2.25H6A2.25 2.25 0 0 1 3.75 18v-2.25ZM13.5 6a2.25 2.25 0 0 1 2.25-2.25H18A2.25 " \
               "2.25 0 0 1 20.25 6v2.25A2.25 2.25 0 0 1 18 10.5h-2.25a2.25 2.25 0 0 1-2.25-2.25V6ZM13.5 " \
               "15.75a2.25 2.25 0 0 1 2.25-2.25H18a2.25 2.25 0 0 1 2.25 2.25V18A2.25 2.25 0 0 1 18 " \
               "20.25h-2.25A2.25 2.25 0 0 1 13.5 18v-2.25Z",
    receipt: "M7.5 3h9A1.5 1.5 0 0 1 18 4.5V21l-3-2-3 2-3-2-3 2V4.5A1.5 1.5 0 0 1 7.5 3ZM9.75 8.25h4.5M9.75 12h4.5",
    bowl: "M3.75 11.25h16.5a8.25 8.25 0 0 1-16.5 0ZM9 20.25h6M9.75 4.5v3m4.5-3v3",
    tag: "M9.568 3H5.25A2.25 2.25 0 0 0 3 5.25v4.318c0 .597.237 1.17.659 1.591l9.581 9.581c.699.699 1.78.872 " \
         "2.607.33a18.095 18.095 0 0 0 5.223-5.223c.542-.827.369-1.908-.33-2.607L11.16 3.66A2.25 2.25 0 0 0 9.568 " \
         "3ZM6 6h.008v.008H6V6Z",
    photo: "m2.25 15.75 5.159-5.159a2.25 2.25 0 0 1 3.182 0l5.159 5.159m-1.5-1.5 1.409-1.409a2.25 2.25 0 0 1 " \
           "3.182 0l2.909 2.909m-18 3.75h16.5a1.5 1.5 0 0 0 1.5-1.5V6a1.5 1.5 0 0 0-1.5-1.5H3.75A1.5 1.5 0 0 0 " \
           "2.25 6v12a1.5 1.5 0 0 0 1.5 1.5Zm10.5-11.25h.008v.008h-.008V8.25Z"
  }.freeze

  ITEM_STATUS_TONES = { "available" => "success", "unavailable" => "warning", "retired" => "neutral" }.freeze
  ORDER_STATUS_TONES = {
    "ordered" => "warning", "preparing" => "primary", "completed" => "success", "cancelled" => "neutral"
  }.freeze

  def format_price(cents)
    number_to_currency(
      cents.to_d / 100,
      unit: Rails.configuration.x.dinner_dash.currency_symbol
    )
  end

  # A delivery fee: "Free" when there is none (pickup), otherwise the price.
  def format_fee(cents)
    cents.zero? ? "Free" : format_price(cents)
  end

  # Icons are decoration, so they are hidden from screen readers.
  # Always pair one with visible text or an aria-label on its button or link.
  def icon(name, classes: "size-5")
    tag.svg(xmlns: "http://www.w3.org/2000/svg", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
      "stroke-width": "1.5", class: classes, aria: { hidden: true }, focusable: "false") do
      tag.path(d: ICON_PATHS.fetch(name), "stroke-linecap": "round", "stroke-linejoin": "round")
    end
  end

  # The restaurant logo: a plate seen from above.
  def brand_mark(classes: "size-8")
    tag.svg(xmlns: "http://www.w3.org/2000/svg", viewBox: "0 0 32 32", class: classes,
      aria: { hidden: true }, focusable: "false") do
      safe_join([
        tag.circle(cx: 16, cy: 16, r: 16, class: "fill-primary"),
        tag.circle(cx: 16, cy: 16, r: 9.5, fill: "none", stroke: "white", "stroke-width": "1.5", opacity: "0.9"),
        tag.circle(cx: 16, cy: 16, r: 3, fill: "white")
      ])
    end
  end

  def status_badge(label, tone)
    tag.span(label, class: "badge badge-#{tone}")
  end

  def item_status_badge(item)
    status_badge(item.status.humanize, ITEM_STATUS_TONES.fetch(item.status))
  end

  def order_status_badge(order)
    status_badge(order.status.humanize, ORDER_STATUS_TONES.fetch(order.status))
  end
end
