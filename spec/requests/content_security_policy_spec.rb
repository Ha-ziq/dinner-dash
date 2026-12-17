require "rails_helper"

RSpec.describe "Content Security Policy", type: :request do
  # A method, not let: let would keep the first response's header after a second request.
  def policy
    response.headers["content-security-policy"]
  end

  def nonce_in_header
    policy[/'nonce-([^']+)'/, 1]
  end

  it "is enforced, so the browser blocks what it does not allow" do
    get root_path

    expect(response.headers["content-security-policy-report-only"]).to be_nil
    expect(policy).to include("default-src 'self'", "img-src 'self' blob:", "object-src 'none'",
      "base-uri 'self'", "form-action 'self'", "frame-ancestors 'none'")
    expect(policy).to match(/script-src 'self' 'nonce-[^']+'; style-src 'self' 'nonce-[^']+'/)
  end

  it "gives the importmap scripts the same nonce the header allows" do
    get root_path

    nonce = nonce_in_header
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("meta[name='csp-nonce']")["content"]).to eq(nonce)
    expect(page.css("script").map { |script| script["nonce"] }).to all(eq(nonce))
  end

  it "uses a new nonce for every response" do
    get root_path
    first_nonce = nonce_in_header
    get root_path

    expect(nonce_in_header).not_to eq(first_nonce)
  end

  # The policy blocks inline style attributes, so no page may use one. Emails are not web pages.
  it "is not broken by inline style attributes in the views" do
    views = Rails.root.glob("app/views/**/*.erb").reject { |path| path.to_s.include?("mailer") }
    with_style = views.select { |path| path.read.match?(/\sstyle=/) }

    expect(with_style.map { |path| path.relative_path_from(Rails.root).to_s }).to be_empty
  end
end
