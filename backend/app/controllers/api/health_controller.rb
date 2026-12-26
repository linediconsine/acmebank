module Api
  # Public, so it stays outside Api::BaseController and its sign-in check.
  class HealthController < ActionController::API
    def show
      database = database_status
      no_store
      render json: {
        status: database,
        environment: Rails.env,
        version: Backend::VERSION,
        uptime_seconds: uptime_seconds,
        checks: { database: database }
      }, status: database == "ok" ? :ok : :service_unavailable
    end

    private

    def database_status
      ActiveRecord::Base.with_connection { |connection| connection.select_value("SELECT 1") }
      "ok"
    rescue StandardError => error
      # The message can name the database host or user, so log only the class.
      Rails.logger.error("Health check database failure: #{error.class}")
      "error"
    end

    def uptime_seconds
      (Process.clock_gettime(Process::CLOCK_MONOTONIC) - Rails.application.config.x.booted_at).to_i
    end
  end
end
