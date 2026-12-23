class CreateGames < ActiveRecord::Migration[7.2]
  def change
    create_table :games do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.integer :disk_count, null: false
      t.string :positions, null: false
      t.text :move_count, null: false, default: "0"
      t.timestamps
    end
  end
end
