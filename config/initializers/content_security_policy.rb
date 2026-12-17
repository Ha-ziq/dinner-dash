# Be sure to restart your server when you modify this file.

# The Content Security Policy tells the browser which sources a page may load scripts, styles and
# images from. Rails already escapes output; this is the second line of defence: if some XSS bug ever
# put a <script> into a page, the browser would refuse to run it because it carries no valid nonce.
# See https://guides.rubyonrails.org/security.html#content-security-policy-header
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self                 # plus the nonce: the importmap and its module script
    policy.style_src :self                  # plus the nonce: Turbo's progress bar <style>
    policy.img_src :self, :blob             # blob: is the admin image preview before upload
    policy.font_src :self
    policy.connect_src :self                # Turbo's fetch requests
    policy.object_src :none
    policy.base_uri :self
    policy.form_action :self
    policy.frame_ancestors :none            # no other site may show the app in a frame
  end

  # A new random nonce for every response. javascript_importmap_tags and Turbo read it from
  # csp_meta_tag; Turbo ignores the nonce when it compares head scripts between visits.
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src style-src]

  # Enforced: the browser blocks anything the policy does not allow. A browser check of every page
  # found no violations in report-only mode first. Set this to true to only log violations while
  # trying out a change to the policy.
  config.content_security_policy_report_only = false
end
