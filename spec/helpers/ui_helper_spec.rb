require 'rails_helper'

RSpec.describe UiHelper, type: :helper do
  describe '#format_price' do
    it 'formats integer cents with the configured currency symbol' do
      expect(helper.format_price(1250)).to eq('$12.50')
    end
  end
end
