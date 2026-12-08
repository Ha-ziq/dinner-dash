class CreateItems < ActiveRecord::Migration[8.1]
  def change
    create_table :items do |t|
      t.references :category, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.integer :price_cents, null: false
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :items, "category_id, lower(name)", unique: true, name: "index_items_on_category_and_lower_name"
    add_check_constraint :items, "price_cents > 0", name: "items_price_cents_positive"
    add_check_constraint :items, "status IN (0, 1, 2)", name: "items_status_valid"
  end
end
