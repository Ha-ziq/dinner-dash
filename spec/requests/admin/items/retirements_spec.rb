require "rails_helper"

RSpec.describe "Admin item retirements", type: :request do
  let(:category) { create(:category) }
  let(:item) { create(:item, category:) }

  it "sends guests to log in and changes nothing" do
    post admin_item_retirement_path(item)
    expect(response).to redirect_to(new_user_session_path)

    delete admin_item_retirement_path(item)
    expect(response).to redirect_to(new_user_session_path)
    expect(item.reload).to be_available
  end

  it "denies customers and changes nothing" do
    sign_in create(:user)

    post admin_item_retirement_path(item)
    expect(response).to have_http_status(:see_other)
    expect(flash[:alert]).to eq("You are not allowed to do that.")
    expect(item.reload).to be_available

    item.update!(status: :retired)
    delete admin_item_retirement_path(item)
    expect(item.reload).to be_retired
  end

  context "when signed in as an admin" do
    before { sign_in create(:user, :admin) }

    it "retires an item with POST and restores it with DELETE" do
      post admin_item_retirement_path(item)
      expect(response).to redirect_to(admin_items_path)
      expect(response).to have_http_status(:see_other)
      expect(flash[:notice]).to eq("Item retired.")
      expect(item.reload).to be_retired

      delete admin_item_retirement_path(item)
      expect(response).to redirect_to(admin_items_path)
      expect(flash[:notice]).to eq("Item restored.")
      expect(item.reload).to be_available
    end

    it "returns to the filtered list after retiring or restoring an item" do
      filtered_list = admin_items_url(search: "Soup", category_id: category.id, status: "all", page: 2)

      post admin_item_retirement_path(item), headers: { "Referer" => filtered_list }
      expect(response).to redirect_to(filtered_list)

      delete admin_item_retirement_path(item), headers: { "Referer" => filtered_list }
      expect(response).to redirect_to(filtered_list)
    end

    it "does not restore an item whose name another item has taken since" do
      item.update!(status: :retired)
      create(:item, name: item.name.upcase)

      delete admin_item_retirement_path(item)

      expect(response).to redirect_to(admin_items_path)
      expect(flash[:alert]).to eq("Can't restore: another item is already named #{item.name}. Rename one of them first.")
      expect(item.reload).to be_retired
    end

    it "returns 404 for an item that does not exist" do
      post admin_item_retirement_path(item_id: 0)

      expect(response).to have_http_status(:not_found)
    end

    it "shows Retire and Restore buttons that use the retirement resource" do
      retired = create(:item, :retired, category:)
      item

      get admin_items_path(status: "all")

      expect(response.body).to include(%(action="#{admin_item_retirement_path(item)}"))
      expect(response.body).to include(%(action="#{admin_item_retirement_path(retired)}"))
      expect(response.body).to include('name="_method" value="delete"')
    end
  end
end
