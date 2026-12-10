require "rails_helper"

RSpec.describe Admin::DashboardHelper, type: :helper do
  describe "#dashboard_range_link" do
    it "marks the current range with aria-current" do
      link = Nokogiri::HTML.fragment(helper.dashboard_range_link("7_days", "7_days")).at_css("a")

      expect(link.text).to eq("Last 7 days")
      expect(link["href"]).to eq("/admin?range=7_days")
      expect(link["aria-current"]).to eq("page")
    end

    it "leaves other ranges unmarked" do
      link = Nokogiri::HTML.fragment(helper.dashboard_range_link("today", "7_days")).at_css("a")

      expect(link["aria-current"]).to be_nil
    end
  end

  describe "#dashboard_period_text" do
    let(:now) { Time.zone.local(2026, 12, 10, 15) }

    it "names today's date" do
      stats = Dashboard::Stats.new(range: "today", now:)

      expect(helper.dashboard_period_text(stats)).to eq("Today, Thu 10 Dec.")
    end

    it "names the first and last day of a longer range" do
      stats = Dashboard::Stats.new(range: "30_days", now:)

      expect(helper.dashboard_period_text(stats)).to eq("From Wed 11 Nov to Thu 10 Dec.")
    end
  end

  describe "#dashboard_range_phrase" do
    it "reads after the word placed" do
      expect(helper.dashboard_range_phrase("today")).to eq("today")
      expect(helper.dashboard_range_phrase("7_days")).to eq("in the last 7 days")
    end
  end

  describe "#dashboard_bar_percent" do
    it "scales a value to the best day as a whole percent" do
      expect(helper.dashboard_bar_percent(2_800, 2_800)).to eq(100)
      expect(helper.dashboard_bar_percent(1_000, 3_000)).to eq(33)
      expect(helper.dashboard_bar_percent(0, 3_000)).to eq(0)
    end

    it "returns 0 instead of dividing by zero when nothing sold" do
      expect(helper.dashboard_bar_percent(0, 0)).to eq(0)
    end
  end

  describe "#dashboard_status_badge" do
    it "uses the order status tone" do
      expect(helper.dashboard_status_badge("ordered")).to include("badge-warning", "Ordered")
      expect(helper.dashboard_status_badge("cancelled")).to include("badge-neutral", "Cancelled")
    end
  end
end
