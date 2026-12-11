class AddConfirmableToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :confirmation_token, :string
    add_column :users, :confirmed_at, :datetime
    add_column :users, :confirmation_sent_at, :datetime
    # The new address while an email change waits for confirmation (Devise reconfirmable).
    add_column :users, :unconfirmed_email, :string
    add_index :users, :confirmation_token, unique: true

    # Accounts made before this feature were never asked to confirm. Without this, the admin and
    # every existing customer could no longer place an order.
    reversible do |direction|
      direction.up { execute "UPDATE users SET confirmed_at = CURRENT_TIMESTAMP WHERE confirmed_at IS NULL" }
    end
  end
end
