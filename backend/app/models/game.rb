class Game < ApplicationRecord
  class InvalidMove < StandardError; end
  # The request does not fit the state of the current round.
  class Conflict < StandardError; end

  MAX_DISKS = 64
  # A move made after asking the solver for help counts as this many moves.
  HINTED_MOVE_COST = 5

  belongs_to :user

  def self.with_user_lock(user)
    attempts = 0
    begin
      transaction(requires_new: true) do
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

  # Returns the saved game untouched, creating one only if the user has none.
  def self.current_for!(user, starting_disks)
    find_by(user_id: user.id) || with_user_lock(user) do
      find_or_create_by!(user_id: user.id) { |game| game.deal_board(starting_disks) }
    end
  end

  # Replaces an unfinished board with a new one at the same level, without points.
  def self.restart_for!(user, starting_disks)
    with_user_lock(user) do
      game = find_or_initialize_by(user_id: user.id)
      raise Conflict, "Continue to the next game first" if game.persisted? && game.complete?

      game.deal_board(game.persisted? ? game.disk_count : starting_disks)
      game.save!
      game
    end
  end

  # Starts the next level once round `round` is complete. Safe to retry: a
  # request for an earlier round returns the current game unchanged.
  def self.continue_for!(user, round)
    with_user_lock(user) do
      game = find_by!(user_id: user.id)
      next game if round < game.round

      raise Conflict, "Finish this game before continuing" unless round == game.round && game.complete?

      game.deal_board([ game.disk_count + 1, MAX_DISKS ].min)
      game.save!
      game
    end
  end

  # Returns the best next move and remembers that it was revealed, so the next
  # move costs HINTED_MOVE_COST. Asking again before moving adds nothing.
  def self.hint_for!(user)
    with_user_lock(user) do
      game = find_by!(user_id: user.id)
      solution = HanoiSolver.new(game.positions).solve
      game.update!(hint_pending: true) if solution.move
      solution
    end
  end

  def self.move_for!(user, disk, destination)
    with_user_lock(user) do
      game = find_by!(user_id: user.id)
      game.move!(disk, destination)
      game
    end
  end

  # Sets up a fresh round without saving it.
  def deal_board(disks)
    positions = Rails.configuration.x.scramble_boards ? HanoiScrambler.new(disks).positions : "A" * disks
    self.round += 1 if persisted?
    assign_attributes(
      disk_count: disks,
      positions: positions,
      move_count: "0",
      initial_optimal: HanoiSolver.new(positions).solve.distance.to_s,
      points_awarded: nil,
      hint_pending: false
    )
  end

  def complete?
    positions == "C" * disk_count
  end

  def board
    rods = { "A" => [], "B" => [], "C" => [] }
    disk_count.downto(1) { |disk| rods.fetch(positions[disk - 1]) << disk }
    {
      disk_count: disk_count,
      rods: rods,
      move_count: move_count,
      complete: complete?,
      round: round,
      points_earned: points_awarded,
      total_score: user.total_score.to_s
    }
  end

  # Call through `move_for!`, which holds the user lock and transaction.
  def move!(disk, destination)
    legal = !complete? && disk.between?(1, disk_count) && HanoiRules::RODS.include?(destination) &&
      HanoiRules.legal_move?(positions, disk, destination)
    raise InvalidMove unless legal

    self.positions = HanoiRules.move(positions, disk, destination)
    self.move_count = (Integer(move_count, 10) + (hint_pending? ? HINTED_MOVE_COST : 1)).to_s
    self.hint_pending = false
    complete? ? save_and_award_points! : save!
  end

  private

  def save_and_award_points!
    self.points_awarded = Scoring.points(optimal: Integer(initial_optimal, 10), moves: Integer(move_count, 10))
    save!
    user.increment!(:total_score, points_awarded)
  end
end
