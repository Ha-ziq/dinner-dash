FactoryBot.define do
  # A guest cart by default. Use the :for_user trait for a logged in customer's cart.
  factory :cart do
    sequence(:token) { |number| format("%032x", number) }

    trait :for_user do
      token { nil }
      user
    end
  end
end
