class User < ApplicationRecord
  # confirmable: the user proves they own their email. Unconfirmed users can log in and browse;
  # only placing an order waits (see config/initializers/devise.rb and Orders::PlaceOrder).
  # lockable and timeoutable (feature 15): lock after failed logins, sign out idle sessions.
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable,
         :lockable, :timeoutable

  # A cart is not order history, so it goes with its user.
  has_one :cart, dependent: :destroy
  # Order history must survive, so a user who has orders cannot be destroyed.
  has_many :orders, dependent: :restrict_with_error

  enum :role, { customer: 0, admin: 1 }, default: :customer, validate: true

  validates :name, presence: true, length: { in: 2..60, allow_blank: true }

  # Devise would resend the same link while it is still valid, with its 3 days counted from the
  # first email. Clearing the token makes every resend a fresh link with a full 3 days; the old
  # link stops working. Nothing is saved when the account needs no confirmation.
  def resend_confirmation_instructions
    if pending_reconfirmation? || !confirmed?
      self.confirmation_token = nil
      # Devise also keeps the last token in memory on this object and would send that one again.
      @raw_confirmation_token = nil
    end
    super
  end

  protected

  # Devise sends its emails (confirmation, password reset) during the request by default. Queued
  # like the order emails, a slow or unreachable mail server can never break sign up or reset.
  # Devise calls this after the record is committed, so the job can load the user by its id.
  def send_devise_notification(notification, *arguments)
    devise_mailer.send(notification, self, *arguments).deliver_later
  end
end
