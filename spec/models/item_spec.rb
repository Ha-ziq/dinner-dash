require "rails_helper"

RSpec.describe Item do
  subject(:item) { build(:item, category:) }

  let(:category) { create(:category) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_length_of(:name).is_at_least(2).is_at_most(80) }
  it { is_expected.to validate_length_of(:description).is_at_most(500) }
  it { is_expected.to have_many(:categorizations).dependent(:destroy) }
  it { is_expected.to have_many(:categories).through(:categorizations) }
  it { is_expected.to define_enum_for(:status).with_values(available: 0, unavailable: 1, retired: 2) }

  it "stores a decimal price as integer cents" do
    item.price = "12.50"

    expect(item).to be_valid
    expect(item.price_cents).to eq(1_250)
    expect(item.price).to eq(BigDecimal("12.50"))
  end

  it "rounds a price to the nearest cent" do
    item.price = "1.235"
    item.valid?

    expect(item.price_cents).to eq(124)
  end

  it "reports a nonnumeric or blank price once, without raising" do
    [ "lunch", "" ].each do |typed|
      item.price = typed

      expect { item.valid? }.not_to raise_error
      expect(item.errors.full_messages).to eq([ "Price must be a number" ])
    end
  end

  it "rejects negative and zero prices with a message that says Price, not price cents" do
    item.price = "-0.01"
    expect(item).not_to be_valid
    expect(item.errors.full_messages).to eq([ "Price must be greater than 0" ])

    item.price = "0"
    expect(item).not_to be_valid
  end

  it "enforces the maximum price with one message in dollars" do
    item.price = "10000.01"

    expect(item).not_to be_valid
    expect(item.errors.full_messages).to eq([ "Price must be less than or equal to 10000.00" ])
  end

  it "still checks price cents set directly, without a typed price" do
    direct = described_class.new(categories: [ category ], name: "Soup", price_cents: Item::PRICE_LIMIT_CENTS + 1)

    expect(direct).not_to be_valid
    expect(direct.errors[:price_cents]).to be_present
  end

  it "reports a blank name once, not also as too short" do
    item.name = ""

    item.valid?
    expect(item.errors[:name]).to eq([ "can't be blank" ])
  end

  it "validates item names without regard to case across the whole menu, not per category" do
    create(:item, category: create(:category), name: "Tomato Soup")
    item.name = "TOMATO SOUP"

    expect(item).not_to be_valid
    expect(item.errors[:name]).to include("has already been taken")
  end

  it "backs name uniqueness with a unique index" do
    create(:item, name: "Tomato Soup")
    duplicate = build(:item, name: "tomato soup")
    # save! without validation also skips the callback that turns price into cents.
    duplicate.price_cents = 650

    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  describe "names of retired items" do
    let!(:retired) { create(:item, :retired, name: "Tomato Soup") }

    it "can be reused by a new item, in any letter case" do
      expect(build(:item, name: "TOMATO SOUP")).to be_valid
    end

    it "are still reserved by unavailable items" do
      create(:item, :unavailable, name: "Pea Soup")

      expect(build(:item, name: "pea soup").tap(&:validate).errors[:name]).to include("has already been taken")
    end

    it "do not need to be unique among retired items" do
      expect(build(:item, :retired, name: "Tomato Soup")).to be_valid
    end

    it "block a restore while another item uses the name" do
      create(:item, name: "Tomato Soup")
      retired.status = :available

      expect(retired).not_to be_valid
      expect(retired.errors[:name]).to include("has already been taken")
    end

    it "are left out of the database index, which still refuses two active items" do
      reused = build(:item, name: "tomato soup").tap { |record| record.price_cents = 650 }
      expect { reused.save!(validate: false) }.not_to raise_error

      duplicate = build(:item, name: "Tomato soup").tap { |record| record.price_cents = 650 }
      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  it "needs at least one category" do
    item.categories = []

    expect(item).not_to be_valid
    expect(item.errors.full_messages).to include("Categories must have at least one selected")
  end

  it "can be in several categories" do
    sides = create(:category, name: "Sides")
    item.categories = [ category, sides ]
    item.save!

    expect(item.reload.categories).to contain_exactly(category, sides)
  end

  it "keeps its saved categories when an update fails" do
    item.save!
    other = create(:category)

    expect(item.update(name: "", category_ids: [ other.id ])).to be(false)
    expect(item.reload.categories).to eq([ category ])
  end

  it "validates image content type and size" do
    item.image.attach(io: StringIO.new("not an image"), filename: "notes.txt", content_type: "text/plain")

    expect(item).not_to be_valid
    expect(item.errors[:image]).to include("must be a PNG, JPEG, or WebP image")
  end

  it "validates image size" do
    item.image.attach(
      io: StringIO.new("a" * (Item::MAX_IMAGE_SIZE + 1)),
      filename: "large.png",
      content_type: "image/png"
    )

    expect(item).not_to be_valid
    expect(item.errors[:image]).to include("must be 5 MB or smaller")
  end

  describe "image width and height" do
    def attach(bytes, filename = "photo.png")
      item.image.attach(io: StringIO.new(bytes), filename:)
      item.tap(&:validate)
    end

    let(:limit_message) { "must be at most 6000 pixels wide and 6000 pixels tall" }

    it "accepts an image of exactly 6000 by 6000 pixels" do
      expect(attach(TestImage.pixel_bomb_png(6000, 6000)).errors[:image]).to be_empty
    end

    it "refuses an image one pixel too wide or too tall" do
      expect(attach(TestImage.blank(6001, 1)).errors[:image]).to eq([ limit_message ])
      item.image.detach
      expect(attach(TestImage.blank(1, 6001)).errors[:image]).to eq([ limit_message ])
    end

    it "checks JPEG and WebP images too" do
      expect(attach(TestImage.blank(6001, 1, format: ".jpg"), "photo.jpg").errors[:image]).to eq([ limit_message ])
      item.image.detach
      expect(attach(TestImage.blank(6001, 1, format: ".webp"), "photo.webp").errors[:image]).to eq([ limit_message ])
    end

    it "refuses a tiny file that claims 50,000 by 50,000 pixels, reading only its header" do
      bomb = TestImage.pixel_bomb_png(50_000, 50_000)

      expect(bomb.bytesize).to be < 100
      expect(attach(bomb).errors[:image]).to eq([ limit_message ])
    end

    it "refuses a file named like an image that libvips cannot read" do
      expect(attach("not really a picture").errors[:image]).to eq([ "could not be read as an image" ])
    end

    it "leaves the file ready to be stored after reading it" do
      attach(TestImage::PNG_BYTES)

      expect(item.attachment_changes["image"].attachable[:io].read).to eq(TestImage::PNG_BYTES)
    end

    it "reads a file opened in text mode completely, as the seeds attach their photos" do
      photo = Rails.root.join("db/seeds/images/apple-crumble.jpg")

      photo.open do |file|
        item.image.attach(io: file, filename: photo.basename, content_type: "image/jpeg")
        expect(item).to be_valid
      end
    end

    it "does not read images that were stored before" do
      stored = create(:item, :with_image)
      expect(Vips::Image).not_to receive(:new_from_buffer)

      expect(Item.find(stored.id)).to be_valid
    end
  end

  it "searches name and description case insensitively and escapes wildcards" do
    matching = create(:item, name: "Crispy Calamari", description: "Fresh calamari")
    nonmatching = create(:item, name: "Crispy Tofu", description: "Fresh and light")

    expect(described_class.search("CALAMARI")).to include(matching)
    expect(described_class.search("100%")).to be_empty
    expect(described_class.search("")).to include(matching, nonmatching)
  end

  it "filters visible, purchasable, and category items" do
    available = create(:item, category:, status: :available)
    unavailable = create(:item, category:, status: :unavailable)
    retired = create(:item, category:, status: :retired)

    expect(described_class.visible).to include(available, unavailable)
    expect(described_class.visible).not_to include(retired)
    expect(described_class.purchasable).to contain_exactly(available)
    expect(described_class.in_category(category.id)).to include(available, unavailable, retired)
  end

  it "treats only available items in active categories as purchasable" do
    inactive_category = create(:category, active: false)
    available = create(:item, category:)
    unavailable = create(:item, :unavailable, category:)
    retired = create(:item, :retired, category:)
    hidden_by_category = create(:item, category: inactive_category)

    expect(described_class.purchasable).to contain_exactly(available)
    expect(available).to be_purchasable
    expect([ unavailable, retired, hidden_by_category ]).to all(satisfy { |record| !record.purchasable? })
  end

  it "knows whether the item has its own menu page" do
    expect(create(:item, :unavailable)).to be_on_menu
    expect(create(:item, :retired)).not_to be_on_menu
    expect(create(:item, category: create(:category, active: false))).not_to be_on_menu
  end

  it "treats the underscore wildcard literally in searches" do
    underscored = create(:item, name: "Soup_of_day")
    plain = create(:item, name: "Soup of day")

    expect(described_class.search("soup_of")).to contain_exactly(underscored)
    expect(described_class.search("soup_of")).not_to include(plain)
  end

  it "shows only visible items from active categories on the menu" do
    inactive_category = create(:category, active: false)
    available = create(:item, category:)
    unavailable = create(:item, :unavailable, category:)
    retired = create(:item, :retired, category:)
    hidden_by_category = create(:item, category: inactive_category)

    expect(described_class.on_menu).to include(available, unavailable)
    expect(described_class.on_menu).not_to include(retired, hidden_by_category)
  end

  it "sorts menu items by name or price and falls back to name" do
    cheap = create(:item, category:, name: "Zucchini Fries", price: "3.00")
    pricey = create(:item, category:, name: "Apple Pie", price: "9.00")

    expect(described_class.sorted_for_menu("name")).to eq([ pricey, cheap ])
    expect(described_class.sorted_for_menu("price_asc")).to eq([ cheap, pricey ])
    expect(described_class.sorted_for_menu("price_desc")).to eq([ pricey, cheap ])
    expect(described_class.sorted_for_menu("DROP TABLE")).to eq([ pricey, cheap ])
  end

  it "uses a readable slug in its URL parameter" do
    item.id = 42
    item.name = "Crispy Calamari"

    expect(item.to_param).to eq("42-crispy-calamari")
  end

  describe "with several categories" do
    let(:starters) { create(:category, name: "Starters", position: 1) }
    let(:sides) { create(:category, name: "Sides", position: 2) }
    let(:closed) { create(:category, name: "Closed", position: 0, active: false) }

    it "is found in each of its categories, and once for a list of them" do
      bread = create(:item, categories: [ starters, sides ])

      expect(described_class.in_category(starters.id)).to contain_exactly(bread)
      expect(described_class.in_category(sides.id)).to contain_exactly(bread)
      expect(described_class.in_category([ starters.id, sides.id ]).to_a).to eq([ bread ])
    end

    it "appears once on the menu and once as purchasable, not once per active category" do
      bread = create(:item, categories: [ starters, sides ])

      expect(described_class.on_menu.to_a).to eq([ bread ])
      expect(described_class.purchasable.to_a).to eq([ bread ])
      expect(described_class.on_menu.count).to eq(1)
    end

    it "stays on the menu while at least one of its categories is active" do
      bread = create(:item, categories: [ closed, sides ])
      hidden = create(:item, categories: [ closed ])

      expect(described_class.on_menu).to contain_exactly(bread)
      expect(described_class.purchasable).to contain_exactly(bread)
      expect(bread).to be_on_menu.and be_purchasable
      expect(hidden).not_to be_on_menu
      expect(hidden).not_to be_purchasable
    end

    it "lists only its active categories, by position, as menu categories" do
      bread = create(:item, categories: [ sides, closed, starters ])

      # Pages always read categories from the database, where the association orders them.
      expect(bread.reload.menu_categories).to eq([ starters, sides ])
    end
  end
end
