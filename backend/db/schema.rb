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

ActiveRecord::Schema[8.1].define(version: 2026_12_26_000000) do
  create_table "games", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "disk_count", null: false
    t.string "positions", null: false
    t.text "move_count", default: "0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "round", default: 1, null: false
    t.text "initial_optimal", null: false
    t.integer "points_awarded"
    t.boolean "hint_pending", default: false, null: false
    t.index ["user_id"], name: "index_games_on_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "language"
    t.string "nickname", null: false
    t.string "nickname_key", null: false
    t.boolean "leaderboard_visible", default: true, null: false
    t.bigint "total_score", default: 0, null: false
    t.string "google_subject"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_subject"], name: "index_users_on_google_subject", unique: true
    t.index ["leaderboard_visible", "total_score"], name: "index_users_on_leaderboard_visible_and_total_score"
    t.index ["nickname_key"], name: "index_users_on_nickname_key", unique: true
  end

  add_foreign_key "games", "users"
end
