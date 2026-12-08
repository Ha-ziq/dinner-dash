require "rails_helper"

RSpec.describe "db/seeds.rb" do
  let(:seed_file) { Rails.root.join("db/seeds.rb") }

  before do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("development"))
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ADMIN_EMAIL").and_return("")
    allow(ENV).to receive(:[]).with("ADMIN_PASSWORD").and_return("")
  end

  it "creates the development admin and sample customer idempotently" do
    expect { load seed_file }.to change(User, :count).by(2)
    expect { load seed_file }.not_to change(User, :count)

    admin = User.find_by!(email: "admin@dinnerdash.test")
    expect(admin).to be_admin
    expect(admin.valid_password?("DinnerDash-Local-2026!")).to be(true)
    expect(User.find_by!(email: "customer@dinnerdash.test")).to be_customer
  end

  it "requires credentials when running outside development" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("production"))

    expect { load seed_file }.to raise_error(SystemExit)
  end
end
