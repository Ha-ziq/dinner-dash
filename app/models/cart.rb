class Cart < ApplicationRecord
  MAX_LINES = Rails.configuration.x.dinner_dash.max_cart_lines

  belongs_to :user, optional: true
  # No dependent: option. The cart_items foreign key has ON DELETE CASCADE, so the database deletes
  # a cart's lines with the cart (one statement instead of loading and destroying each line).
  has_many :cart_items, inverse_of: :cart

  validates :user_id, uniqueness: true, allow_nil: true
  validates :token, uniqueness: true, allow_nil: true
  validate :user_or_token_present

  scope :stale_guest_carts, lambda {
    where(user_id: nil).where(updated_at: ...Rails.configuration.x.dinner_dash.guest_cart_expiry_days.days.ago)
  }

  # Returns how many carts were deleted. Works through 1,000 carts at a time: one SELECT of ids and
  # one DELETE per batch, and the database cascades to the lines. Each DELETE repeats the stale
  # condition, so a cart a guest touched a moment ago is kept.
  def self.purge_stale_guest_carts
    stale_guest_carts.in_batches.delete_all
  end

  # A new cart is saved in the same transaction as its first line,
  # so a failed first add never leaves an empty cart behind.
  def add_item(item, quantity = 1)
    line = nil
    transaction do
      save! if new_record?
      line = cart_items.find_or_initialize_by(item:)
      line.quantity = line.new_record? ? quantity : line.quantity_after_adding(quantity)
      raise ActiveRecord::Rollback unless line.save
    end
    forget_lines
    line
  end

  def update_quantity(item, quantity)
    line = cart_items.find_by!(item:)
    forget_lines if line.update(quantity:)
    line
  end

  def remove_item(item)
    line = cart_items.find_by!(item:).destroy!
    forget_lines
    line
  end

  # Lines with their items and categories, loaded once per request.
  def lines
    @lines ||= ordered_lines.to_a
  end

  # Only the cart page shows photos, so other pages skip loading them.
  def lines_with_images
    @lines = ordered_lines.includes(item: { image_attachment: :blob }).to_a
  end

  def total_quantity
    lines.sum(&:quantity)
  end

  # Problem lines are left out: the cart only charges for what can be ordered now.
  def subtotal_cents
    purchasable_lines.sum(&:line_total_cents)
  end

  def empty?
    lines.empty?
  end

  # Called after an order is placed. The cart row stays so the customer keeps the same cart.
  # One DELETE for every line plus one touch: 2 queries for any cart, where destroy_all loaded the
  # lines and deleted them one by one. The :delete_all argument matters: without it, has_many with
  # no dependent option sets cart_id to NULL instead. CartItem has no destroy callbacks; if one is
  # ever added, this must go back to destroy_all.
  def clear!
    cart_items.delete_all(:delete_all)
    touch
    forget_lines
  end

  # Reads the lines again from the database, for example after locking the cart row.
  def reload_lines
    forget_lines
    lines
  end

  # Why this cart cannot be ordered right now, or nil when it can.
  def checkout_problem
    if empty?
      "Your cart is empty. Add something from the menu first."
    elsif problem_lines.any?
      "Some items in your cart can't be ordered right now. Remove them to check out."
    end
  end

  def purchasable_lines
    lines.select(&:purchasable?)
  end

  def problem_lines
    lines.reject(&:purchasable?)
  end

  private

  def ordered_lines
    cart_items.includes(item: :categories).order(:created_at, :id)
  end

  def forget_lines
    @lines = nil
  end

  def user_or_token_present
    errors.add(:base, "A cart needs a user or a guest token") if user_id.blank? && token.blank?
  end
end
