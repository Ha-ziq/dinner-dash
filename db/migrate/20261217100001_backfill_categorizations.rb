# Gives every existing item a link to the category it has today, so no item loses its category.
# Plain SQL instead of models: the Item model changes in this same release, and a migration must
# keep working whatever the models look like later.
class BackfillCategorizations < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      INSERT INTO categorizations (item_id, category_id, created_at, updated_at)
      SELECT id, category_id, NOW(), NOW() FROM items
    SQL
  end

  # Runs after RemoveCategoryIdFromItems has been rolled back, which already copied the links
  # back into items.category_id.
  def down
    execute "DELETE FROM categorizations"
  end
end
