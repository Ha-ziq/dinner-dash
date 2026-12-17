require "rails_helper"

RSpec.describe "Admin items", type: :request do
  let(:category) { create(:category) }
  let(:attributes) do
    { name: "Tomato Soup", category_ids: [ "", category.id.to_s ], description: "Roasted tomatoes",
      price: "6.50", status: "available" }
  end

  it "redirects guests from item pages and actions to sign in" do
    item = create(:item)

    get admin_items_path
    expect(response).to redirect_to(new_user_session_path)
    get new_admin_item_path
    expect(response).to redirect_to(new_user_session_path)
    post admin_items_path, params: { item: attributes }
    expect(response).to redirect_to(new_user_session_path)
    get edit_admin_item_path(item)
    expect(response).to redirect_to(new_user_session_path)
    patch admin_item_path(item), params: { item: attributes }
    expect(response).to redirect_to(new_user_session_path)
    patch retire_admin_item_path(item)
    expect(response).to redirect_to(new_user_session_path)
    patch restore_admin_item_path(item)
    expect(response).to redirect_to(new_user_session_path)
  end

  it "denies item pages and actions to customers" do
    sign_in create(:user)
    item = create(:item)

    get admin_items_path
    expect(response).to have_http_status(:see_other)
    get new_admin_item_path
    expect(response).to have_http_status(:see_other)
    post admin_items_path, params: { item: attributes }
    expect(response).to have_http_status(:see_other)
    get edit_admin_item_path(item)
    expect(response).to have_http_status(:see_other)
    patch admin_item_path(item), params: { item: attributes }
    expect(response).to have_http_status(:see_other)
    patch retire_admin_item_path(item)
    expect(response).to have_http_status(:see_other)
    patch restore_admin_item_path(item)
    expect(response).to have_http_status(:see_other)
    expect(item.reload).to be_available
  end

  context "when signed in as an admin" do
    before { sign_in create(:user, :admin) }

    it "asks for confirmation in the app's dialog before retiring" do
      create(:item)

      get admin_items_path

      expect(response.body).to include('data-confirm-button="Retire item"', 'data-controller="confirm-dialog"')
    end

    it "lists, creates, edits, retires, and restores items" do
      get admin_items_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Items")

      post admin_items_path, params: { item: attributes }
      item = Item.find_by!(name: "Tomato Soup")
      expect(response).to redirect_to(admin_items_path)
      expect(item.price_cents).to eq(650)

      get edit_admin_item_path(item)
      expect(response).to have_http_status(:ok)

      patch admin_item_path(item), params: { item: attributes.merge(name: "Tomato Bisque", price: "7.25") }
      expect(response).to redirect_to(admin_items_path)
      expect(item.reload).to have_attributes(name: "Tomato Bisque", price_cents: 725)

      patch retire_admin_item_path(item)
      expect(response).to redirect_to(admin_items_path)
      expect(item.reload).to be_retired

      patch restore_admin_item_path(item)
      expect(response).to redirect_to(admin_items_path)
      expect(item.reload).to be_available
    end

    it "returns to the filtered list after retiring or restoring an item" do
      item = create(:item, category:)
      filtered_list = admin_items_url(search: "Soup", category_id: category.id, status: "all", page: 2)

      patch retire_admin_item_path(item), headers: { "Referer" => filtered_list }
      expect(response).to redirect_to(filtered_list)

      patch restore_admin_item_path(item), headers: { "Referer" => filtered_list }
      expect(response).to redirect_to(filtered_list)
    end

    it "shows the saved price with two decimals in the edit form" do
      item = create(:item, category:, price: "4")

      get edit_admin_item_path(item)

      expect(response.body).to include('value="4.00"')
    end

    # One request per example: a request that fails this way does not save the sign-in session.
    it "answers 400 Bad Request when the item fields are not a hash" do
      expect { post admin_items_path, params: { item: "Soup" } }.not_to change(Item, :count)
      expect(response).to have_http_status(:bad_request)
    end

    it "answers 400 Bad Request when the item fields are missing" do
      item = create(:item)

      patch admin_item_path(item), params: { name: "Soup" }

      expect(response).to have_http_status(:bad_request)
      expect(item.reload.name).not_to eq("Soup")
    end

    it "renders invalid item submissions with status 422" do
      post admin_items_path, params: { item: attributes.merge(price: "not money") }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Price must be a number")
    end

    it "shows each problem once in plain words when the form is sent empty" do
      post admin_items_path, params: { item: { name: "", category_ids: [ "" ], price: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body.scan("Price must be a number").size).to eq(1)
      expect(response.body.scan("Categories must have at least one selected").size).to eq(1)
      expect(response.body).not_to include("Price cents", "too short")
    end

    it "creates an item in several categories and lists them all" do
      sides = create(:category, name: "Sides")

      post admin_items_path, params: { item: attributes.merge(category_ids: [ "", category.id.to_s, sides.id.to_s ]) }

      expect(Item.find_by!(name: "Tomato Soup").categories).to contain_exactly(category, sides)
      get admin_items_path
      expect(response.body).to include(Item.find_by!(name: "Tomato Soup").categories.map(&:name).join(", "))
    end

    it "keeps the item's categories when every box is unticked" do
      item = create(:item, category:)

      patch admin_item_path(item), params: { item: { category_ids: [ "" ] } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Categories must have at least one selected")
      expect(item.reload.categories).to eq([ category ])
    end

    it "keeps an inactive category ticked in the edit form, so saving does not drop it" do
      closed = create(:category, name: "Winter Specials", active: false)
      item = create(:item, categories: [ category, closed ])

      get edit_admin_item_path(item)

      expect(response.body).to include("Winter Specials (inactive)")
      expect(response.body).to match(/value="#{closed.id}"[^>]*checked|checked[^>]*value="#{closed.id}"/)
    end

    it "filters the list by any of an item's categories" do
      sides = create(:category, name: "Sides")
      create(:item, categories: [ category, sides ], name: "Garlic Bread")
      create(:item, category:, name: "Tomato Soup")

      get admin_items_path, params: { category_id: sides.id }

      expect(response.body).to include("Garlic Bread")
      expect(response.body).not_to include("Tomato Soup")
    end

    it "sends a page past the end to the last page, keeping the filters" do
      create(:item, category:, name: "Tomato Soup")

      get admin_items_path, params: { search: "Soup", status: "all", page: 99 }
      expect(response).to redirect_to("/admin/items?page=1&search=Soup&status=all")

      follow_redirect!
      expect(response.body).to include("Tomato Soup")
    end

    it "filters by search, category, and status and keeps filters in pagination links" do
      21.times { |number| create(:item, category:, name: "Soup #{number}", status: :available) }
      create(:item, category:, name: "Hidden Soup", status: :retired)

      get admin_items_path, params: { search: "Soup", category_id: category.id, status: "available" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Page 1 of 2")
      expect(response.body).to include("search=Soup")
      expect(response.body).to include("category_id=#{category.id}")
      expect(response.body).to include("status=available")
      expect(response.body).not_to include("Hidden Soup")
    end

    it "defaults to non-retired items and permits filtering retired items" do
      visible_item = create(:item, name: "Visible Soup")
      retired_item = create(:item, :retired, name: "Archived Soup")

      get admin_items_path
      expect(response.body).to include("Visible Soup")
      expect(response.body).not_to include("Archived Soup")

      get admin_items_path, params: { status: "retired" }
      expect(response.body).to include("Archived Soup")
      expect(response.body).not_to include("Visible Soup")
      expect(retired_item).to be_retired
    end

    it "does not define a destroy route for items" do
      expect do
        Rails.application.routes.recognize_path("/admin/items/1", method: :delete)
      end.to raise_error(ActionController::RoutingError)
    end
  end
end
