# Categories now live in categorizations. The old column and its per-category name index go.
class RemoveCategoryIdFromItems < ActiveRecord::Migration[8.1]
  def up
    remove_index :items, name: "index_items_on_category_and_lower_name"
    remove_reference :items, :category, foreign_key: true, index: true
  end

  # Puts one category back on each item: its first linked category by position, then name.
  def down
    add_reference :items, :category, foreign_key: true, index: true
    execute <<~SQL
      UPDATE items SET category_id = (
        SELECT categorizations.category_id
        FROM categorizations
        JOIN categories ON categories.id = categorizations.category_id
        WHERE categorizations.item_id = items.id
        ORDER BY categories.position, categories.name
        LIMIT 1
      )
    SQL
    change_column_null :items, :category_id, false
    add_index :items, "category_id, lower(name)", unique: true, name: "index_items_on_category_and_lower_name"
  end
end
