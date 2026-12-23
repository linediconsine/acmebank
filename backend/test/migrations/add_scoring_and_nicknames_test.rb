require "test_helper"
require "minitest/mock"

class AddScoringAndNicknamesTest < ActiveSupport::TestCase
  # A throwaway database holding the schema and data from before this migration.
  class LegacyDatabase < ActiveRecord::Base
    self.abstract_class = true
  end

  EARLIER = %w[20261222000000_create_users 20261222000001_create_games 20261223000000_add_language_to_users]
  SCORING = "20261223000001_add_scoring_and_nicknames"

  setup do
    LegacyDatabase.establish_connection(adapter: "sqlite3", database: ":memory:")
    @db = LegacyDatabase.lease_connection
    EARLIER.each { |name| migrate(name) }
    insert_user(1, "ana@example.com")
    insert_user(2, "ben@example.com")
    insert_game(user_id: 1, disk_count: 3, positions: "BAA", move_count: "1")
    insert_game(user_id: 2, disk_count: 64, positions: "C" * 64, move_count: "18446744073709551615")
  end

  teardown { LegacyDatabase.remove_connection }

  test "existing accounts get distinct private-safe nicknames and stay visible" do
    migrate(SCORING)

    users = @db.select_all("SELECT * FROM users ORDER BY id").to_a
    users.each do |user|
      assert_match(/\APlayer-\h{8}\z/, user["nickname"])
      assert_equal user["nickname"].downcase, user["nickname_key"]
      assert_equal 1, user["leaderboard_visible"]
      assert_equal 0, user["total_score"]
      assert_equal "digest-#{user["id"]}", user["password_digest"]
    end
    assert_equal 2, users.map { |user| user["nickname_key"] }.uniq.size
  end

  test "existing games keep their boards and are never awarded retroactively" do
    migrate(SCORING)

    games = @db.select_all("SELECT * FROM games ORDER BY user_id").to_a
    assert_equal [ "BAA", "1", "7" ], games.first.values_at("positions", "move_count", "initial_optimal")
    assert_equal [ "C" * 64, "18446744073709551615" ], games.last.values_at("positions", "initial_optimal")
    assert_equal [ 1, 1 ], games.map { |game| game["round"] }
    assert_equal [ nil, nil ], games.map { |game| game["points_awarded"] }
  end

  test "a generated nickname collision is retried" do
    values = %w[aaaaaaaa aaaaaaaa bbbbbbbb]
    SecureRandom.stub(:hex, ->(_bytes) { values.shift }) { migrate(SCORING) }

    nicknames = @db.select_values("SELECT nickname FROM users ORDER BY id")
    assert_equal %w[Player-aaaaaaaa Player-bbbbbbbb], nicknames
  end

  test "rolling back removes the new columns and keeps existing data" do
    migrate(SCORING)
    migrate(SCORING, :down)

    assert_not @db.column_exists?(:users, :nickname)
    assert_not @db.column_exists?(:games, :round)
    assert_equal 2, @db.select_value("SELECT COUNT(*) FROM games")
  end

  private

  def migrate(name, direction = :up)
    require Rails.root.join("db/migrate/#{name}").to_s
    migration = name.split("_", 2).last.camelize.constantize.new
    verbose, ActiveRecord::Migration.verbose = ActiveRecord::Migration.verbose, false
    migration.exec_migration(@db, direction)
  ensure
    ActiveRecord::Migration.verbose = verbose unless verbose.nil?
  end

  def insert_user(id, email)
    @db.execute(<<~SQL)
      INSERT INTO users (id, email, password_digest, created_at, updated_at)
      VALUES (#{id}, '#{email}', 'digest-#{id}', '2026-01-01', '2026-01-01')
    SQL
  end

  def insert_game(user_id:, disk_count:, positions:, move_count:)
    @db.execute(<<~SQL)
      INSERT INTO games (user_id, disk_count, positions, move_count, created_at, updated_at)
      VALUES (#{user_id}, #{disk_count}, '#{positions}', '#{move_count}', '2026-01-01', '2026-01-01')
    SQL
  end
end
