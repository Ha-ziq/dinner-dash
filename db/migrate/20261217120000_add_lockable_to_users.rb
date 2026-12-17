# Devise lockable: counts failed logins and locks the account after too many (feature 15).
# Existing users start at 0 failed attempts and unlocked, so nobody is affected by the deploy.
class AddLockableToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :failed_attempts, :integer, default: 0, null: false
    add_column :users, :unlock_token, :string
    add_column :users, :locked_at, :datetime
    add_index :users, :unlock_token, unique: true
  end
end
