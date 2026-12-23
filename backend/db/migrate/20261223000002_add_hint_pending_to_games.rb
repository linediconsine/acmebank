class AddHintPendingToGames < ActiveRecord::Migration[8.1]
  def change
    add_column :games, :hint_pending, :boolean, null: false, default: false
  end
end
