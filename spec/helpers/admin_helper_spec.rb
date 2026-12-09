require 'rails_helper'

RSpec.describe AdminHelper, type: :helper do
  describe '#admin_nav_link' do
    it 'marks the link as the current page inside its section' do
      allow(helper).to receive(:controller_path).and_return('admin/items')

      html = helper.admin_nav_link('Items', '/admin/items', icon_name: :bowl, section: 'admin/items')

      expect(html).to include('href="/admin/items"', 'aria-current="page"', 'Items', '<svg')
    end

    it 'does not mark the link as current in another section' do
      allow(helper).to receive(:controller_path).and_return('admin/categories')

      html = helper.admin_nav_link('Items', '/admin/items', icon_name: :bowl, section: 'admin/items')

      expect(html).not_to include('aria-current')
    end
  end

  describe '#price_field_value' do
    it 'shows a converted price with two decimals' do
      %w[4 7.5].zip(%w[4.00 7.50]).each do |typed, shown|
        item = build(:item, price: typed)
        item.valid?

        expect(helper.price_field_value(item)).to eq(shown)
      end
    end

    it 'shows input that is not a number as it was typed' do
      item = build(:item, price: 'not money')
      item.valid?

      expect(helper.price_field_value(item)).to eq('not money')
    end

    it 'is blank for a new item without a price' do
      expect(helper.price_field_value(Item.new)).to be_nil
    end
  end
end
