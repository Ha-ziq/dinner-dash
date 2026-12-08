categories = {
  "Starters" => [
    [ "Tomato Soup", "Slow-roasted tomatoes with basil and cream.", "6.50" ],
    [ "Garlic Bread", "Toasted sourdough with garlic butter and parsley.", "5.00" ],
    [ "Crispy Calamari", "Lightly fried calamari with lemon aioli.", "9.50" ],
    [ "House Salad", "Mixed greens, cucumber, tomato, and house vinaigrette.", "7.00" ]
  ],
  "Mains" => [
    [ "Roast Chicken", "Herb-roasted chicken with seasonal vegetables.", "18.00" ],
    [ "Beef Burger", "Grilled beef, cheddar, lettuce, and house sauce.", "16.50" ],
    [ "Mushroom Risotto", "Creamy arborio rice with wild mushrooms.", "15.00" ],
    [ "Grilled Salmon", "Grilled salmon with lemon and roasted potatoes.", "21.00" ]
  ],
  "Desserts" => [
    [ "Chocolate Cake", "Dark chocolate cake with vanilla cream.", "8.00" ],
    [ "Apple Crumble", "Baked apples with oat crumble and custard.", "7.50" ],
    [ "Lemon Tart", "Sharp lemon curd in a crisp pastry shell.", "7.00" ],
    [ "Vanilla Pudding", "House-made vanilla pudding with berries.", "6.50" ]
  ],
  "Drinks" => [
    [ "Fresh Lemonade", "Fresh lemon juice with a touch of cane sugar.", "4.00" ],
    [ "Iced Tea", "Brewed black tea served over ice.", "3.50" ],
    [ "Sparkling Water", "Chilled sparkling mineral water.", "3.00" ],
    [ "House Coffee", "Freshly brewed medium-roast coffee.", "3.50" ]
  ]
}.freeze

categories.each_with_index do |(category_name, items), position|
  category = Category.find_or_initialize_by(slug: category_name.parameterize)
  category.assign_attributes(name: category_name, position:, active: true)
  category.save!

  items.each do |name, description, price|
    item = category.items.find_or_initialize_by(name:)
    item.assign_attributes(description:, price:, status: :available)
    item.save!

    image_path = Rails.root.join("db/seeds/images/#{item.name.parameterize}.jpg")
    if image_path.file? && !item.image.attached?
      image_path.open do |file|
        item.image.attach(io: file, filename: image_path.basename, content_type: "image/jpeg")
      end
    end
  end
end
