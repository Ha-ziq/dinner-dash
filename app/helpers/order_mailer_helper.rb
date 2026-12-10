# Wording shared by the HTML and text versions of the order emails.
module OrderMailerHelper
  def status_email_message(status, changed_by)
    case status
    when "preparing" then "The kitchen has started on your order."
    when "completed" then "Your order is complete. Thank you for ordering with us."
    when "cancelled"
      changed_by == "customer" ? "You cancelled this order." : "The restaurant cancelled this order."
    end
  end

  def fulfillment_email_heading(order)
    order.delivery? ? "Delivery to" : "Pickup"
  end

  def pickup_email_note
    "Collect your order from #{Rails.configuration.x.dinner_dash.restaurant_name}."
  end
end
