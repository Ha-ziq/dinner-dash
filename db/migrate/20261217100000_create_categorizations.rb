# The bridge table between items and categories: one row per link, so an item can be in many categories.
class CreateCategorizations < ActiveRecord::Migration[8.1]
  def change
    create_table :categorizations do |t|
      t.references :item, null: false, foreign_key: true
      # The unique index below starts with category_id, so it already serves lookups by category.
      t.references :category, null: false, foreign_key: true, index: false
      t.timestamps
    end

    add_index :categorizations, [ :category_id, :item_id ], unique: true
  end
end
