module Admin
  class DashboardController < BaseController
    def show
      @stats = Dashboard::Stats.new(range: params[:range])
    end
  end
end
