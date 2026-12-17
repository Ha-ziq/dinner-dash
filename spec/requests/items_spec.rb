require "rails_helper"

RSpec.describe "Storefront items", type: :request do
  let(:category) { create(:category, name: "Mains") }

  it "shows a visible item with its details" do
    item = create(:item, :with_image, category:, name: "Roast Chicken", description: "Herb roasted.", price: "18.00")

    get item_path(item)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("<title>Roast Chicken | Dinner Dash</title>")
    expect(response.body).to include("Roast Chicken", "Herb roasted.", "$18.00", 'aria-label="Breadcrumb"')
    expect(response.body).to include("Add to cart")
  end

  it "marks an unavailable item as sold out" do
    item = create(:item, :unavailable, category:)

    get item_path(item)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Sold out", "This item is sold out right now.")
  end

  it "returns 404 for a retired item" do
    item = create(:item, :retired, category:)

    get item_path(item)

    expect(response).to have_http_status(:not_found)
  end

  it "returns 404 for an item in an inactive category" do
    item = create(:item, category: create(:category, active: false))

    get item_path(item)

    expect(response).to have_http_status(:not_found)
  end

  it "returns 404 for an unknown item" do
    get item_path("999999-missing")

    expect(response).to have_http_status(:not_found)
  end

  it "shows up to four other visible items from the same category" do
    item = create(:item, category:, name: "Roast Chicken")
    others = 5.times.map { |number| create(:item, :with_image, category:, name: "Other #{number + 1}") }
    create(:item, :retired, category:, name: "Retired Dish")
    create(:item, category: create(:category), name: "Elsewhere Dish")

    get item_path(item)

    expect(response.body).to include("More from Mains")
    expect(response.body).to include(*others.first(4).map(&:name))
    expect(response.body).not_to include("Other 5", "Retired Dish", "Elsewhere Dish")
  end

  it "links every active category of an item and shows related items from all of them" do
    sides = create(:category, name: "Sides", position: 2)
    closed = create(:category, name: "Closed Menu", active: false)
    category.update!(position: 1)
    item = create(:item, categories: [ sides, category, closed ], name: "Garlic Bread")
    create(:item, category:, name: "Roast Chicken")
    create(:item, category: sides, name: "French Fries")

    get item_path(item)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(root_path(category: "mains"), root_path(category: "sides"))
    expect(response.body).to include("More from Mains and Sides", "Roast Chicken", "French Fries")
    expect(response.body).not_to include("Closed Menu")
  end

  it "shows an item while one of its categories is still active" do
    item = create(:item, categories: [ create(:category, active: false), category ])

    get item_path(item)

    expect(response).to have_http_status(:ok)
  end

  it "does not need a signed-in user" do
    item = create(:item, category:)

    get item_path(item)

    expect(response).to have_http_status(:ok)
  end
end
