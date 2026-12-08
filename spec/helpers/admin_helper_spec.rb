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
end
