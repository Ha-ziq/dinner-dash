module Admin
  module DashboardHelper
    RANGE_LABELS = { "today" => "Today", "7_days" => "Last 7 days", "30_days" => "Last 30 days" }.freeze
    RANGE_PHRASES = { "today" => "today", "7_days" => "in the last 7 days", "30_days" => "in the last 30 days" }.freeze
    DAY_FORMAT = "%a %-d %b".freeze

    def dashboard_range_label(range)
      RANGE_LABELS.fetch(range)
    end

    # Fits after "Placed": "Placed today", "Placed in the last 7 days".
    def dashboard_range_phrase(range)
      RANGE_PHRASES.fetch(range)
    end

    # The page description with the real dates, so the admin sees which days are counted.
    def dashboard_period_text(stats)
      first_day = stats.period.begin.to_date
      last_day = stats.period.end.to_date
      return "Today, #{l(last_day, format: DAY_FORMAT)}." if first_day == last_day

      "From #{l(first_day, format: DAY_FORMAT)} to #{l(last_day, format: DAY_FORMAT)}."
    end

    # One option of the range switcher. Looks like a filter chip; the current range is dark.
    def dashboard_range_link(range, current_range)
      current = range == current_range
      classes = class_names(
        "focus-ring inline-flex min-h-10 shrink-0 items-center rounded-full border px-4 text-sm font-medium transition-colors",
        current ? "border-ink bg-ink text-white" : "border-line bg-surface text-ink hover:border-ink/40"
      )
      link_to dashboard_range_label(range), admin_root_path(range:), class: classes,
        aria: (current ? { current: "page" } : {})
    end

    # The same badge as an order's status, for a status name without an order (status breakdown).
    def dashboard_status_badge(status)
      status_badge(status.humanize, UiHelper::ORDER_STATUS_TONES.fetch(status))
    end

    # Width of a daily bar as a whole percent of the best day. 0 when there are no sales at all.
    def dashboard_bar_percent(value, best)
      return 0 unless best.positive?

      value * 100 / best
    end
  end
end
