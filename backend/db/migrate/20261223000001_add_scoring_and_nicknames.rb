class AddScoringAndNicknames < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :nickname, :string
    add_column :users, :nickname_key, :string
    add_column :users, :leaderboard_visible, :boolean, null: false, default: true
    add_column :users, :total_score, :bigint, null: false, default: 0

    add_column :games, :round, :integer, null: false, default: 1
    # Decimal text, like move_count: a 64-disk distance does not fit in 64 bits.
    add_column :games, :initial_optimal, :text
    # Stays NULL for games finished before scoring existed, which earn nothing.
    add_column :games, :points_awarded, :integer

    backfill_nicknames
    backfill_initial_optimal

    change_column_null :users, :nickname, false
    change_column_null :users, :nickname_key, false
    change_column_null :games, :initial_optimal, false
    add_index :users, :nickname_key, unique: true
    add_index :users, %i[leaderboard_visible total_score]
  end

  def down
    remove_index :users, %i[leaderboard_visible total_score]
    remove_index :users, :nickname_key
    remove_columns :users, :nickname, :nickname_key, :leaderboard_visible, :total_score
    remove_columns :games, :round, :initial_optimal, :points_awarded
  end

  private

  # Existing players get a random name that reveals nothing about their email.
  def backfill_nicknames
    taken = Set.new
    connection.select_values("SELECT id FROM users ORDER BY id").each do |id|
      nickname = unused_nickname(taken)
      taken << nickname.downcase
      connection.update(<<~SQL)
        UPDATE users
        SET nickname = #{connection.quote(nickname)}, nickname_key = #{connection.quote(nickname.downcase)}
        WHERE id = #{connection.quote(id)}
      SQL
    end
  end

  def unused_nickname(taken)
    loop do
      nickname = "Player-#{SecureRandom.hex(4)}"
      return nickname unless taken.include?(nickname.downcase)
    end
  end

  # Every earlier game started with all disks on A, which takes 2^n - 1 moves.
  def backfill_initial_optimal
    connection.select_rows("SELECT id, disk_count FROM games").each do |id, disk_count|
      optimal = (1 << disk_count) - 1
      connection.update(<<~SQL)
        UPDATE games SET initial_optimal = #{connection.quote(optimal.to_s)} WHERE id = #{connection.quote(id)}
      SQL
    end
  end
end
