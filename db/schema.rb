# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_17_170000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "cart_items", force: :cascade do |t|
    t.bigint "cart_id", null: false
    t.bigint "item_id", null: false
    t.integer "quantity", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cart_id", "item_id"], name: "index_cart_items_on_cart_id_and_item_id", unique: true
    t.index ["cart_id"], name: "index_cart_items_on_cart_id"
    t.index ["item_id"], name: "index_cart_items_on_item_id"
    t.check_constraint "quantity <= 20", name: "cart_items_quantity_within_limit"
    t.check_constraint "quantity > 0", name: "cart_items_quantity_positive"
  end

  create_table "carts", force: :cascade do |t|
    t.bigint "user_id"
    t.string "token"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token"], name: "index_carts_on_token", unique: true
    t.index ["updated_at"], name: "index_carts_on_updated_at"
    t.index ["user_id"], name: "index_carts_on_user_id", unique: true
    t.check_constraint "user_id IS NOT NULL OR token IS NOT NULL", name: "carts_owner_present"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.text "description"
    t.integer "position", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_categories_on_lower_name", unique: true
    t.index ["slug"], name: "index_categories_on_slug", unique: true
    t.check_constraint "\"position\" >= 0", name: "categories_position_nonnegative"
    t.check_constraint "char_length(name::text) >= 2 AND char_length(name::text) <= 40", name: "categories_name_length"
  end

  create_table "categorizations", force: :cascade do |t|
    t.bigint "item_id", null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id", "item_id"], name: "index_categorizations_on_category_id_and_item_id", unique: true
    t.index ["item_id"], name: "index_categorizations_on_item_id"
  end

  create_table "items", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.integer "price_cents", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_items_on_lower_name_not_retired", unique: true, where: "(status <> 2)"
    t.check_constraint "char_length(description) <= 500", name: "items_description_length"
    t.check_constraint "char_length(name::text) >= 2 AND char_length(name::text) <= 80", name: "items_name_length"
    t.check_constraint "price_cents <= 1000000", name: "items_price_cents_within_limit"
    t.check_constraint "price_cents > 0", name: "items_price_cents_positive"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2])", name: "items_status_valid"
  end

  create_table "order_items", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "item_id", null: false
    t.string "item_name", null: false
    t.integer "unit_price_cents", null: false
    t.integer "quantity", null: false
    t.integer "line_total_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["item_id"], name: "index_order_items_on_item_id"
    t.index ["order_id", "item_id"], name: "index_order_items_on_order_id_and_item_id", unique: true
    t.check_constraint "line_total_cents = (unit_price_cents * quantity)", name: "order_items_line_total_consistent"
    t.check_constraint "quantity > 0", name: "order_items_quantity_positive"
    t.check_constraint "unit_price_cents > 0", name: "order_items_unit_price_positive"
  end

  create_table "orders", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "order_number", null: false
    t.integer "status", default: 0, null: false
    t.integer "fulfillment_type", null: false
    t.string "customer_name", null: false
    t.string "phone", null: false
    t.string "address_line1"
    t.string "address_line2"
    t.string "city"
    t.string "postal_code"
    t.text "notes"
    t.integer "subtotal_cents", null: false
    t.integer "delivery_fee_cents", null: false
    t.integer "total_cents", null: false
    t.datetime "placed_at", null: false
    t.datetime "preparing_at"
    t.datetime "completed_at"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["completed_at"], name: "index_orders_on_completed_at"
    t.index ["order_number"], name: "index_orders_on_order_number", unique: true
    t.index ["placed_at"], name: "index_orders_on_placed_at"
    t.index ["status"], name: "index_orders_on_status"
    t.index ["user_id"], name: "index_orders_on_user_id"
    t.check_constraint "(preparing_at IS NULL OR preparing_at >= placed_at) AND (completed_at IS NULL OR completed_at >= preparing_at) AND (cancelled_at IS NULL OR cancelled_at >= COALESCE(preparing_at, placed_at))", name: "orders_status_times_in_order"
    t.check_constraint "(status = 2) = (completed_at IS NOT NULL)", name: "orders_completed_at_matches_status"
    t.check_constraint "(status = 3) = (cancelled_at IS NOT NULL)", name: "orders_cancelled_at_matches_status"
    t.check_constraint "char_length(address_line1::text) <= 100", name: "orders_address_line1_length"
    t.check_constraint "char_length(address_line2::text) <= 100", name: "orders_address_line2_length"
    t.check_constraint "char_length(city::text) <= 100", name: "orders_city_length"
    t.check_constraint "char_length(customer_name::text) >= 2 AND char_length(customer_name::text) <= 60", name: "orders_customer_name_length"
    t.check_constraint "char_length(notes) <= 300", name: "orders_notes_length"
    t.check_constraint "char_length(phone::text) >= 7 AND char_length(phone::text) <= 20", name: "orders_phone_length"
    t.check_constraint "char_length(postal_code::text) <= 20", name: "orders_postal_code_length"
    t.check_constraint "fulfillment_type <> 0 OR address_line1 IS NOT NULL AND city IS NOT NULL", name: "orders_delivery_address_present"
    t.check_constraint "fulfillment_type = ANY (ARRAY[0, 1])", name: "orders_fulfillment_type_valid"
    t.check_constraint "status = 0 AND preparing_at IS NULL OR (status = ANY (ARRAY[1, 2])) AND preparing_at IS NOT NULL OR status = 3", name: "orders_preparing_at_matches_status"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2, 3])", name: "orders_status_valid"
    t.check_constraint "subtotal_cents >= 0 AND delivery_fee_cents >= 0", name: "orders_amounts_nonnegative"
    t.check_constraint "total_cents = (subtotal_cents + delivery_fee_cents)", name: "orders_total_consistent"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "name", null: false
    t.integer "role", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
    t.check_constraint "char_length(name::text) >= 2 AND char_length(name::text) <= 60", name: "users_name_length"
    t.check_constraint "role = ANY (ARRAY[0, 1])", name: "users_role_valid"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "cart_items", "carts", on_delete: :cascade
  add_foreign_key "cart_items", "items"
  add_foreign_key "carts", "users"
  add_foreign_key "categorizations", "categories"
  add_foreign_key "categorizations", "items"
  add_foreign_key "order_items", "items", on_delete: :restrict
  add_foreign_key "order_items", "orders"
  add_foreign_key "orders", "users"
end
