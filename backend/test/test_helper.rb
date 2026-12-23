ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    def create_user(email:, password: "a secure password", nickname: "Player #{SecureRandom.hex(4)}", **attributes)
      User.create!(email:, password:, nickname:, **attributes)
    end

    # A game on an unscrambled board, so tests can make predictable moves.
    def start_game(user, disk_count = 3)
      Game.find_or_initialize_by(user:).tap do |game|
        game.update!(disk_count:, positions: "A" * disk_count, move_count: "0",
          initial_optimal: ((1 << disk_count) - 1).to_s)
      end
    end
  end
end
