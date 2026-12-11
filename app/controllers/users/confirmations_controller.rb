# Devise's confirmation pages with friendlier endings: a second click on a used link is not an
# error, a bad link gets one plain sentence, and a signed-in user who asks for a new link goes back
# to the page they came from instead of the log in page.
class Users::ConfirmationsController < Devise::ConfirmationsController
  LINK_PROBLEMS = {
    expired: "This link has expired. Request a new one below.",
    email_taken: "That email address is already used by another account, so your email was not changed.",
    invalid: "This link is not valid. Request a new one below."
  }.freeze

  # GET /users/confirmation?confirmation_token=...
  def show
    self.resource = resource_class.confirm_by_token(params[:confirmation_token])

    if resource.errors.empty?
      set_flash_message!(:notice, :confirmed)
    elsif resource.errors.of_kind?(:email, :already_confirmed)
      set_flash_message!(:notice, :already_confirmed)
    else
      @link_problem = LINK_PROBLEMS.fetch(link_problem_kind)
      return render :new, status: :unprocessable_content
    end
    redirect_to after_confirmation_path_for(resource_name, resource), status: :see_other
  end

  protected

  # Only these pages offer a "Resend" button, so only they are accepted as a way back.
  def after_resending_confirmation_instructions_path_for(resource_name)
    return super unless signed_in?(resource_name)

    [ cart_path, edit_user_registration_path ].find { |path| path == params[:return_to] } || root_path
  end

  private

  def link_problem_kind
    if resource.errors.of_kind?(:email, :confirmation_period_expired)
      :expired
    elsif resource.errors.of_kind?(:email, :taken)
      :email_taken
    else
      :invalid
    end
  end
end
