class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.text :description
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :categories, "lower(name)", unique: true, name: "index_categories_on_lower_name"
    add_index :categories, :slug, unique: true
    add_check_constraint :categories, "position >= 0", name: "categories_position_nonnegative"
  end
end
