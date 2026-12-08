FactoryBot.define do
  factory :item do
    association :category
    sequence(:name) { |number| "Menu item #{number}" }
    description { "A sample menu item." }
    price { "12.50" }
    status { :available }

    trait :unavailable do
      status { :unavailable }
    end

    trait :retired do
      status { :retired }
    end

    trait :with_image do
      after(:build) do |item|
        item.image.attach(io: StringIO.new(TestImage::PNG_BYTES), filename: "sample.png", content_type: "image/png")
      end
    end
  end
end
