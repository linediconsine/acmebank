class Game < ApplicationRecord
  class InvalidMove < StandardError; end

  belongs_to :user

  def self.with_user_lock(user)
    attempts = 0
    begin
      transaction do
        # SQLite does not support row-level SELECT FOR UPDATE; acquire a write lock first.
        User.where(id: user.id).update_all("updated_at = updated_at")
        yield
      end
    rescue ActiveRecord::StatementInvalid => error
      raise unless error.cause.is_a?(SQLite3::BusyException) && (attempts += 1) <= 40

      sleep 0.025
      retry
    end
  end

  def self.start_for!(user, disk_count)
    with_user_lock(user) do
      game = find_or_initialize_by(user_id: user.id)
      game.update!(initial_state(disk_count))
      game
    end
  end

  # Returns the saved game untouched, creating one only if the user has none.
  def self.current_for!(user, disk_count)
    find_by(user_id: user.id) || with_user_lock(user) do
      find_or_create_by!(user_id: user.id) { |game| game.assign_attributes(initial_state(disk_count)) }
    end
  end

  def self.initial_state(disk_count)
    { disk_count: disk_count, positions: "A" * disk_count, move_count: "0" }
  end
  private_class_method :initial_state

  def board
    rods = { "A" => [], "B" => [], "C" => [] }
    disk_count.downto(1) { |disk| rods.fetch(positions[disk - 1]) << disk }
    { disk_count: disk_count, rods: rods, move_count: move_count, complete: positions == "C" * disk_count }
  end

  def self.move_for!(user, disk, destination)
    with_user_lock(user) do
      game = find_by!(user_id: user.id)
      game.move!(disk, destination)
      game
    end
  end

  def move!(disk, destination)
    index = disk - 1
    raise InvalidMove unless disk.between?(1, disk_count) && %w[A B C].include?(destination)

    source = positions[index]
    target_top = positions.index(destination)
    raise InvalidMove if source == destination || positions.index(source) != index || (target_top && target_top < index)

    next_positions = positions.dup
    next_positions[index] = destination
    update!(positions: next_positions, move_count: (Integer(move_count, 10) + 1).to_s)
  end
end
