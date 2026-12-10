require 'rails_helper'

RSpec.describe UiHelper, type: :helper do
  describe '#format_price' do
    it 'formats integer cents with the configured currency symbol' do
      expect(helper.format_price(1250)).to eq('$12.50')
    end
  end

  describe '#format_fee' do
    it 'says Free for no fee and formats any other fee as a price' do
      expect(helper.format_fee(0)).to eq('Free')
      expect(helper.format_fee(300)).to eq('$3.00')
    end
  end

  describe '#icon' do
    it 'renders a decorative inline SVG with the requested classes' do
      html = helper.icon(:plus, classes: 'size-4')

      expect(html).to include('<svg', 'class="size-4"', 'aria-hidden="true"', UiHelper::ICON_PATHS[:plus])
    end

    it 'raises for an unknown icon name so typos are caught early' do
      expect { helper.icon(:not_an_icon) }.to raise_error(KeyError)
    end
  end

  describe '#brand_mark' do
    it 'renders the decorative logo' do
      expect(helper.brand_mark).to include('<svg', 'aria-hidden="true"', 'fill-primary')
    end
  end

  describe '#status_badge' do
    it 'renders a text badge with the tone class' do
      expect(helper.status_badge('Active', 'success')).to eq('<span class="badge badge-success">Active</span>')
    end
  end

  describe '#order_status_badge' do
    it 'maps each order status to a tone' do
      expect(helper.order_status_badge(build_stubbed(:order, status: :ordered))).to include('badge-warning', 'Ordered')
      expect(helper.order_status_badge(build_stubbed(:order, status: :preparing))).to include('badge-primary', 'Preparing')
      expect(helper.order_status_badge(build_stubbed(:order, status: :completed))).to include('badge-success', 'Completed')
      expect(helper.order_status_badge(build_stubbed(:order, status: :cancelled))).to include('badge-neutral', 'Cancelled')
    end
  end

  describe '#item_status_badge' do
    it 'maps each item status to a tone' do
      expect(helper.item_status_badge(build_stubbed(:item, status: :available))).to include('badge-success', 'Available')
      expect(helper.item_status_badge(build_stubbed(:item, status: :unavailable))).to include('badge-warning', 'Unavailable')
      expect(helper.item_status_badge(build_stubbed(:item, status: :retired))).to include('badge-neutral', 'Retired')
    end
  end
end
