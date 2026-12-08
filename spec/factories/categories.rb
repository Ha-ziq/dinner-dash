FactoryBot.define do
  factory :category do
    sequence(:name) { |number| "Category #{number}" }
    description { "A menu category." }
    sequence(:position)
    active { true }
  end
end
