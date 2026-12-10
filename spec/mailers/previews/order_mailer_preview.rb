# Open http://localhost:3000/rails/mailers/order_mailer while bin/dev runs.
# The previews use orders already in the development database (bin/rails db:seed adds demo orders).
# They only read data, so they change nothing.
class OrderMailerPreview < ActionMailer::Preview
  def confirmation_delivery
    OrderMailer.confirmation(sample_order(:delivery))
  end

  def confirmation_pickup
    OrderMailer.confirmation(sample_order(:pickup))
  end

  def status_changed_preparing
    OrderMailer.status_changed(sample_order, "preparing", "restaurant")
  end

  def status_changed_completed
    OrderMailer.status_changed(sample_order, "completed", "restaurant")
  end

  def status_changed_cancelled_by_customer
    OrderMailer.status_changed(sample_order, "cancelled", "customer")
  end

  def status_changed_cancelled_by_restaurant
    OrderMailer.status_changed(sample_order, "cancelled", "restaurant")
  end

  private

  def sample_order(fulfillment_type = :delivery)
    Order.where(fulfillment_type:).order(:id).first || Order.order(:id).first!
  end
end
