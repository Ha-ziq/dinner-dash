categories = {
  "Breakfast" => [
    [ "Pancake Stack", "Fluffy buttermilk pancakes with banana and maple syrup.", "9.00" ],
    [ "French Toast", "Brioche French toast with blueberries and banana.", "9.50" ],
    [ "Avocado Toast", "Smashed avocado on seeded rye with a soft-boiled egg.", "10.00" ],
    [ "Strawberry Yogurt Pot", "Creamy yogurt layered with fresh strawberries.", "6.00" ]
  ],
  "Starters" => [
    [ "Tomato Soup", "Slow-roasted tomatoes with basil and cream.", "6.50" ],
    [ "Garlic Bread", "Toasted sourdough with garlic butter and parsley.", "5.00" ],
    [ "Crispy Calamari", "Lightly fried calamari with lemon aioli.", "9.50" ],
    [ "House Salad", "Mixed greens, cucumber, tomato, and house vinaigrette.", "7.00" ],
    [ "Beef Meatballs", "Pan-seared beef meatballs on a bed of rocket.", "8.50" ]
  ],
  "Mains" => [
    [ "Roast Chicken", "Herb-roasted chicken with seasonal vegetables.", "18.00" ],
    [ "Beef Burger", "Grilled beef, cheddar, lettuce, and house sauce.", "16.50" ],
    [ "Mushroom Risotto", "Creamy arborio rice with wild mushrooms.", "15.00" ],
    [ "Grilled Salmon", "Grilled salmon with lemon and roasted potatoes.", "21.00" ]
  ],
  "Pizza" => [
    [ "Margherita Pizza", "Tomato, fresh mozzarella, and basil on a wood-fired base.", "13.00" ],
    [ "Pepperoni Pizza", "Tomato, mozzarella, and plenty of spicy pepperoni.", "15.00" ],
    [ "Four Cheese Pizza", "Mozzarella, cheddar, parmesan, and gorgonzola.", "15.50" ],
    [ "BBQ Chicken Pizza", "Smoky BBQ sauce, grilled chicken, red onion, and cilantro.", "16.50" ]
  ],
  "Pasta" => [
    [ "Spaghetti Carbonara", "Spaghetti with crispy pancetta, egg, and parmesan.", "14.50" ],
    [ "Penne Arrabbiata", "Penne in a spicy tomato and garlic sauce.", "12.50" ],
    [ "Shrimp Spaghetti", "Spaghetti with garlic shrimp and cherry tomatoes.", "17.50" ],
    [ "Creamy Beef Fettuccine", "Fettuccine with beef strips and mushrooms in cream sauce.", "16.00" ]
  ],
  "Sides" => [
    [ "French Fries", "Crispy golden fries with sea salt.", "4.50" ],
    [ "Onion Rings", "Beer-battered onion rings with a crunchy coating.", "5.50" ],
    [ "Chicken Wings", "Sticky glazed wings with a yogurt dip.", "9.00" ],
    [ "Chicken Tenders", "Breaded chicken strips with garlic mayo.", "8.50" ],
    [ "Mac and Cheese", "Elbow macaroni baked in a rich cheese sauce.", "6.50" ]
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
    # Names are unique across the menu. The category is only added, never replaced, so categories an
    # admin added later survive a second seed run.
    item = Item.find_or_initialize_by(name:)
    item.assign_attributes(description:, price:, status: :available)
    item.categories << category unless item.categories.include?(category)
    item.save!

    image_path = Rails.root.join("db/seeds/images/#{item.name.parameterize}.jpg")
    if image_path.file? && !item.image.attached?
      image_path.open do |file|
        item.image.attach(io: file, filename: image_path.basename, content_type: "image/jpeg")
      end
    end
  end
end
