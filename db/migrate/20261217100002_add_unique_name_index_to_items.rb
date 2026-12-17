# One item can now be in many categories, so a name is unique across the whole menu instead of
# inside one category. lower(name) makes "Fries" and "FRIES" count as the same name.
class AddUniqueNameIndexToItems < ActiveRecord::Migration[8.1]
  def change
    add_index :items, "lower(name)", unique: true, name: "index_items_on_lower_name"
  end
end
