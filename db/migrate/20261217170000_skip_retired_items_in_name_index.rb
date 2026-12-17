# Items are retired, never deleted, so a unique index over every row kept a retired name taken forever.
# The partial index only holds rows that are not retired: their names stay free to reuse.
# 2 is Item.statuses[:retired]; SQL does not know the Rails enum, so the number is written here.
class SkipRetiredItemsInNameIndex < ActiveRecord::Migration[8.1]
  def up
    remove_index :items, name: "index_items_on_lower_name"
    add_index :items, "lower(name)", unique: true, where: "status <> 2", name: "index_items_on_lower_name_not_retired"
  end

  # Fails if a retired item shares a name with another item: the old rule cannot hold for that data.
  def down
    remove_index :items, name: "index_items_on_lower_name_not_retired"
    add_index :items, "lower(name)", unique: true, name: "index_items_on_lower_name"
  end
end
