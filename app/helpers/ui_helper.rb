module UiHelper
  def format_price(cents)
    number_to_currency(
      cents.to_d / 100,
      unit: Rails.configuration.x.dinner_dash.currency_symbol
    )
  end
end
