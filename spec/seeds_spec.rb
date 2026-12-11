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

  it "creates the seeded accounts confirmed, without sending confirmation emails" do
    expect { load seed_file }.not_to have_enqueued_mail(Devise::Mailer, :confirmation_instructions)

    expect(User.find_by!(email: "admin@dinnerdash.test")).to be_confirmed
    expect(User.find_by!(email: "customer@dinnerdash.test")).to be_confirmed
  end

  it "confirms a seeded account that is not confirmed yet when run again" do
    load seed_file
    User.find_by!(email: "customer@dinnerdash.test").update_column(:confirmed_at, nil)

    load seed_file

    expect(User.find_by!(email: "customer@dinnerdash.test")).to be_confirmed
  end

  it "adds demo orders in every status once, with totals that add up" do
    expect { load seed_file }.to change(Order, :count).by(7)
    expect { load seed_file }.not_to change(Order, :count)

    orders = User.find_by!(email: "customer@dinnerdash.test").orders
    expect(orders.distinct.pluck(:status)).to match_array(Order.statuses.keys)
    expect(orders.pickup).to all(have_attributes(address_line1: nil, delivery_fee_cents: 0))
    expect(orders.completed).to all(have_attributes(completed_at: be_present, preparing_at: be_present))
    expect(orders.map { |order| order.order_items.sum(&:line_total_cents) }).to eq(orders.map(&:subtotal_cents))
    expect(orders.maximum(:placed_at)).to be <= Time.current
  end

  it "requires credentials when running outside development" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("production"))

    expect { load seed_file }.to raise_error(SystemExit)
  end
end
