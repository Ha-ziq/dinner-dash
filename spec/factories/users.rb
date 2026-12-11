FactoryBot.define do
  factory :user do
    name { "Taylor Customer" }
    sequence(:email) { |number| "customer#{number}@example.test" }
    password { "password123" }
    password_confirmation { password }
    # Confirmed by default (no confirmation email), like every account before feature 14.
    confirmed_at { Time.current }

    trait :admin do
      role { :admin }
    end

    # A new sign up that has not clicked the email link yet. Devise queues a confirmation email.
    trait :unconfirmed do
      confirmed_at { nil }
    end
  end
end
