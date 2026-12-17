module Admin
  module Items
    # Retiring an item creates its retirement and restoring it destroys the retirement. Only the
    # item's status changes: items are never deleted, so old orders keep working.
    class RetirementsController < Admin::BaseController
      before_action :set_item

      # POST /admin/items/:item_id/retirement
      def create
        authorize @item, :retire?
        @item.update!(status: :retired)
        # Back to the list the admin came from, so search, filters and page stay as they were.
        redirect_back_or_to admin_items_path, notice: "Item retired.", status: :see_other
      end

      # DELETE /admin/items/:item_id/retirement
      def destroy
        authorize @item, :restore?
        # A new item may have taken this name while it was retired; restoring it then would make two.
        if @item.update(status: :available)
          redirect_back_or_to admin_items_path, notice: "Item restored.", status: :see_other
        else
          redirect_back_or_to admin_items_path, status: :see_other,
            alert: "Can't restore: another item is already named #{@item.name}. Rename one of them first."
        end
      end

      private

      def set_item
        @item = Item.find(params[:item_id])
      end
    end
  end
end
