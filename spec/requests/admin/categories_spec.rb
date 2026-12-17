require "rails_helper"

RSpec.describe "Admin categories", type: :request do
  let(:attributes) { { name: "Starters", description: "Small plates", position: 1, active: "1" } }

  it "redirects guests from category pages and actions to sign in" do
    category = create(:category)

    get admin_categories_path
    expect(response).to redirect_to(new_user_session_path)
    get new_admin_category_path
    expect(response).to redirect_to(new_user_session_path)
    post admin_categories_path, params: { category: attributes }
    expect(response).to redirect_to(new_user_session_path)
    get edit_admin_category_path(category)
    expect(response).to redirect_to(new_user_session_path)
    patch admin_category_path(category), params: { category: attributes }
    expect(response).to redirect_to(new_user_session_path)
    delete admin_category_path(category)
    expect(response).to redirect_to(new_user_session_path)
  end

  it "denies category pages and actions to customers" do
    sign_in create(:user)
    category = create(:category)

    get admin_categories_path
    expect(response).to have_http_status(:see_other)
    get new_admin_category_path
    expect(response).to have_http_status(:see_other)
    post admin_categories_path, params: { category: attributes }
    expect(response).to have_http_status(:see_other)
    get edit_admin_category_path(category)
    expect(response).to have_http_status(:see_other)
    patch admin_category_path(category), params: { category: attributes }
    expect(response).to have_http_status(:see_other)
    delete admin_category_path(category)
    expect(response).to have_http_status(:see_other)
    expect(category.reload).to be_present
  end

  context "when signed in as an admin" do
    before { sign_in create(:user, :admin) }

    # One request per example: a request that fails this way does not save the sign-in session.
    it "answers 400 Bad Request when the category fields are not a hash" do
      expect { post admin_categories_path, params: { category: "Starters" } }.not_to change(Category, :count)
      expect(response).to have_http_status(:bad_request)
    end

    it "answers 400 Bad Request when the category fields are missing" do
      category = create(:category)

      patch admin_category_path(category), params: { name: "Starters" }

      expect(response).to have_http_status(:bad_request)
      expect(category.reload.name).not_to eq("Starters")
    end

    it "lists, creates, edits, and deletes empty categories" do
      get admin_categories_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Categories")

      post admin_categories_path, params: { category: attributes }
      category = Category.find_by!(slug: "starters")
      expect(response).to redirect_to(admin_categories_path)
      expect(category).to have_attributes(name: "Starters", position: 1, active: true)

      get edit_admin_category_path(category)
      expect(response).to have_http_status(:ok)

      patch admin_category_path(category), params: { category: attributes.merge(name: "Small Plates") }
      expect(response).to redirect_to(admin_categories_path)
      expect(category.reload.name).to eq("Small Plates")

      expect { delete admin_category_path(category) }.to change(Category, :count).by(-1)
      expect(response).to redirect_to(admin_categories_path)
    end

    it "asks for confirmation in the app's dialog before deleting" do
      create(:category)

      get admin_categories_path

      expect(response.body).to include('data-turbo-confirm="Delete this category?"',
        'data-confirm-button="Delete category"', 'data-controller="confirm-dialog"')
    end

    it "shows the number of items in each category, including zero for an empty one" do
      full_category = create(:category, name: "Mains")
      create_list(:item, 2, category: full_category)
      create(:category, name: "Empty Shelf")
      # An item in two categories counts once in each.
      create(:item, categories: [ full_category, create(:category, name: "Sides") ])

      get admin_categories_path

      rows = Nokogiri::HTML(response.body).css("tbody tr")
      item_count_for = ->(name) { rows.find { |row| row.at_css("th").text.include?(name) }.css("td").first.text.strip }
      expect(item_count_for.call("Mains")).to eq("3")
      expect(item_count_for.call("Sides")).to eq("1")
      expect(item_count_for.call("Empty Shelf")).to eq("0")
    end

    it "renders invalid category submissions with status 422" do
      post admin_categories_path, params: { category: attributes.merge(name: "A") }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Name is too short")
    end

    it "prevents deleting a category that contains items" do
      category = create(:category)
      create(:item, category:)

      delete admin_category_path(category)

      expect(response).to redirect_to(admin_categories_path)
      expect(flash[:alert]).to eq("This category has items. Deactivate it instead.")
      expect(category).to be_persisted
    end
  end
end
