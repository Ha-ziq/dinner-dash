module Admin
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action { authorize :admin, :access? }
    after_action :verify_authorized

    layout "admin"
  end
end
