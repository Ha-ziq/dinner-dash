class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include CurrentCart

  before_action :configure_permitted_parameters, if: :devise_controller?

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from Pagy::RangeError, with: :redirect_to_last_page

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
    alert = "You are not allowed to do that."
    if !user_signed_in?
      redirect_to new_user_session_path, alert: "Please log in to continue.", status: :see_other
    elsif came_from_account_page?
      redirect_to root_path, alert:, status: :see_other
    else
      redirect_back_or_to root_path, alert:, status: :see_other, allow_other_host: false
    end
  end

  # Right after logging in or signing up, the previous page is the login or sign up form. Sending a
  # signed-in user back there only shows Devise's "You are already signed in." and hides the real reason.
  def came_from_account_page?
    URI.parse(request.referer.to_s).path.to_s.start_with?("/users")
  rescue URI::InvalidURIError
    false
  end

  def record_not_found
    render file: Rails.public_path.join("404.html"), status: :not_found, layout: false
  end

  # Keeps the search, filters and sort, and only swaps the page number. The URL is built from the
  # current path, not url_for, so query keys such as host can never send the visitor to another site.
  def redirect_to_last_page(error)
    query = request.query_parameters.merge("page" => error.pagy.last).to_query
    redirect_to "#{request.path}?#{query}", status: :see_other
  end
end
