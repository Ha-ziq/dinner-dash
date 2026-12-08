FactoryBot.define do
  factory :user do
    name { "Taylor Customer" }
    sequence(:email) { |number| "customer#{number}@example.test" }
    password { "password123" }
    password_confirmation { password }

    trait :admin do
      role { :admin }
    end
  end
end
