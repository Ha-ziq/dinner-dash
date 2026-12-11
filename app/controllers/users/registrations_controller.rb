class Users::RegistrationsController < Devise::RegistrationsController
  private

  # Fills the names and addresses used in config/locales/devise.en.yml. Overrides the plain
  # set_flash_message because Devise's update uses it directly (set_flash_message! also calls it).
  def set_flash_message(key, kind, options = {})
    if key == :notice && kind == :signed_up
      options = options.merge(first_name: resource.name.split.first, email: resource.email)
    elsif key == :notice && kind == :update_needs_confirmation
      options = options.merge(email: resource.unconfirmed_email)
    end

    super
  end
end
