class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include CurrentCart

  before_action :configure_permitted_parameters, if: :devise_controller?

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  protected

  def after_sign_in_path_for(resource)
    stored_location_for(resource) || (resource.admin? ? admin_root_path : root_path)
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :name ])
    devise_parameter_sanitizer.permit(:account_update, keys: [ :name ])
  end

  private

  def user_not_authorized
    if user_signed_in?
      redirect_back_or_to root_path, alert: "You are not allowed to do that.", status: :see_other,
        allow_other_host: false
    else
      redirect_to new_user_session_path, alert: "Please log in to continue.", status: :see_other
    end
  end

  def record_not_found
    render file: Rails.public_path.join("404.html"), status: :not_found, layout: false
  end
end
