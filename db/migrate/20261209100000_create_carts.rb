class CreateCarts < ActiveRecord::Migration[8.1]
  def change
    create_table :carts do |t|
      t.references :user, foreign_key: true, index: { unique: true }
      t.string :token, index: { unique: true }
      t.timestamps
    end

    add_index :carts, :updated_at
    add_check_constraint :carts, "user_id IS NOT NULL OR token IS NOT NULL", name: "carts_owner_present"
  end
end
