ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    setup { Rack::Attack.cache.store.clear }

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

    def sign_in_browser(user, password: "a secure password")
      address = user.email.bytes.reduce(0) { |sum, byte| (sum + byte) % 250 } + 1
      headers = { "REMOTE_ADDR" => "198.51.100.#{address}" }
      previous = ActionController::Base.allow_forgery_protection
      ActionController::Base.allow_forgery_protection = false
      post "/login", params: { email: user.email, password: }, headers:
    ensure
      if defined?(previous)
        ActionController::Base.allow_forgery_protection = previous
      end
    end
  end
end
