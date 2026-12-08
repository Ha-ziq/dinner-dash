class Users::RegistrationsController < Devise::RegistrationsController
  private

  def set_flash_message!(key, kind, options = {})
    if key == :notice && kind == :signed_up
      options = options.merge(first_name: resource.name.split.first)
    end

    super
  end
end
