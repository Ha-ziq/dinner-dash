require "rails_helper"

RSpec.describe "Menu", type: :request do
  let(:starters) { create(:category, name: "Starters", position: 1) }
  let(:mains) { create(:category, name: "Mains", position: 2) }

  def position_of(text)
    response.body.index(text) || raise("#{text} not found in the page")
  end

  it "is the home page and lists only items customers should see" do
    create(:item, :with_image, category: starters, name: "Tomato Soup")
    create(:item, :unavailable, category: starters, name: "Garlic Bread")
    create(:item, :retired, category: starters, name: "Old Salad")
    create(:item, category: create(:category, name: "Hidden", active: false), name: "Secret Stew")

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("<title>Menu | Dinner Dash</title>")
    expect(response.body).to include("Tomato Soup", "Garlic Bread", "Sold out")
    expect(response.body).not_to include("Old Salad", "Secret Stew")
  end

  it "shows only active categories with visible items as filters, in position order" do
    create(:item, category: mains)
    create(:item, category: starters)
    create(:item, :retired, category: create(:category, name: "Specials"))
    create(:item, category: create(:category, name: "Closed", active: false))

    get root_path

    expect(response.body).to include('value="starters"', 'value="mains"')
    expect(response.body).not_to include('value="specials"', 'value="closed"')
    expect(position_of('value="starters"')).to be < position_of('value="mains"')
  end

  it "filters by category slug" do
    create(:item, category: starters, name: "Tomato Soup")
    create(:item, category: mains, name: "Roast Chicken")

    get root_path(category: "mains")

    expect(response.body).to include("Roast Chicken")
    expect(response.body).not_to include("Tomato Soup")
    expect(response.body).to match(/value="mains" checked="checked"|checked="checked"[^>]*value="mains"/)
  end

  it "lists an item in two categories once on the full menu and under each category" do
    create(:item, categories: [ starters, mains ], name: "Garlic Bread")

    get root_path
    expect(response.body.scan(">Garlic Bread<").size).to eq(1)
    expect(response.body).to match(/\b1 item\b/)

    [ "starters", "mains" ].each do |slug|
      get root_path(category: slug)
      expect(response.body).to include("Garlic Bread")
    end
  end

  # Add to cart normally answers with a Turbo Stream. When it is answered with a redirect instead
  # (an expired session, feature 15), the whole page must update, not only the results frame.
  it "lets buttons inside the results frame act on the whole page" do
    create(:item, category: starters)

    get root_path

    expect(response.body).to match(/<turbo-frame(?=[^>]*\bid="menu_results")(?=[^>]*\btarget="_top")/)
  end

  it "shows the empty state for an unknown category instead of an error" do
    create(:item, category: starters, name: "Tomato Soup")

    get root_path(category: "does-not-exist")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("No items match your search.", "Clear filters")
    expect(response.body).not_to include("Tomato Soup")
  end

  it "searches names and descriptions case insensitively and shows the result count" do
    create(:item, category: starters, name: "Crispy Calamari")
    create(:item, category: mains, name: "Roast Chicken", description: "With CALAMARI butter")
    create(:item, category: mains, name: "Beef Burger")

    get root_path(q: "calamari")

    expect(response.body).to include("Crispy Calamari", "Roast Chicken", "2 items for 'calamari'")
    expect(response.body).not_to include("Beef Burger")
  end

  it "treats % and _ in the search text literally" do
    create(:item, category: starters, name: "Soup of the day")
    create(:item, category: starters, name: "100% Juice")

    get root_path(q: "%")
    expect(response.body).to include("100% Juice")
    expect(response.body).not_to include("Soup of the day")

    get root_path(q: "_")
    expect(response.body).to include("No items match your search.")
  end

  it "trims the search text and limits it to 60 characters" do
    create(:item, category: starters, name: "Tomato Soup")

    get root_path(q: "  tomato  ")
    expect(response.body).to include("Tomato Soup", 'value="tomato"')

    get root_path(q: "a" * 70)
    expect(response.body).to include("value=\"#{'a' * 60}\"")
    expect(response.body).not_to include("a" * 61)
  end

  it "sorts by price and falls back to name for an unknown sort" do
    create(:item, category: starters, name: "Zucchini Fries", price: "3.00")
    create(:item, category: starters, name: "Apple Pie", price: "9.00")

    get root_path(sort: "price_asc")
    expect(position_of("Zucchini Fries")).to be < position_of("Apple Pie")

    get root_path(sort: "price_desc")
    expect(position_of("Apple Pie")).to be < position_of("Zucchini Fries")

    get root_path(sort: "nonsense")
    expect(response).to have_http_status(:ok)
    expect(position_of("Apple Pie")).to be < position_of("Zucchini Fries")
  end

  it "paginates 12 items per page and keeps filters in page links" do
    13.times { |number| create(:item, category: starters, name: format("Dish %02d", number + 1)) }

    get root_path(category: "starters")
    expect(response.body).to include("Dish 12", "Page 1 of 2")
    expect(response.body).not_to include("Dish 13")
    expect(response.body).to include("category=starters&amp;page=2")

    get root_path(category: "starters", page: 2)
    expect(response.body).to include("Dish 13")
    expect(response.body).not_to include("Dish 01")
  end

  it "handles bad page values without an error" do
    create(:item, category: starters, name: "Tomato Soup")

    get root_path(page: "abc")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Tomato Soup")
  end

  it "sends a page past the end to the last page, keeping the filters" do
    13.times { |number| create(:item, category: starters, name: format("Dish %02d", number + 1)) }

    get root_path(category: "starters", sort: "price_desc", page: 999)
    expect(response).to redirect_to("/?category=starters&page=2&sort=price_desc")
    expect(response).to have_http_status(:see_other)

    follow_redirect!
    expect(response.body).to include("Page 2 of 2")
    expect(response.body).not_to include("The menu is empty")
  end

  it "keeps the past-the-end redirect on this site whatever the query says" do
    create(:item, category: starters)

    get root_path(page: 5, host: "evil.example", protocol: "https")

    expect(URI(response.location).host).to eq("www.example.com")
  end

  it "shows a plain empty state when the menu has no items" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("The menu is empty right now.")
  end

  it "renders the results inside a Turbo Frame that updates the URL" do
    get root_path

    frame = Nokogiri::HTML(response.body).at_css("turbo-frame#menu_results")

    expect(frame).to be_present
    expect(frame["data-turbo-action"]).to eq("advance")
  end
end
