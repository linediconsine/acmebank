require_relative "boot"
require_relative "version"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
# require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
# require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Backend
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.2
    config.i18n.available_locales = %i[en es]
    config.i18n.default_locale = :en
    config.i18n.fallbacks = [ :en ]
    # The URL prefix the app is mounted under; see config.ru.
    config.relative_url_root = "/games"
    # New rounds start from a random board; tests may turn this off.
    config.x.scramble_boards = true
    config.exceptions_app = lambda do |env|
      request = ActionDispatch::Request.new(env)
      public_exceptions = ActionDispatch::PublicExceptions.new(Rails.public_path)
      if env["action_dispatch.original_path"].to_s.start_with?("/api/") ||
          env["action_dispatch.original_request_method"] == "HEAD" || !request.format.html?
        public_exceptions.call(env)
      else
        begin
          ErrorsController.action(:show).call(env)
        rescue ActionView::Template::Error, ActionView::MissingTemplate => error
          Rails.logger.error("Unable to render localized error page: #{error.class}")
          status = request.path_info.delete_prefix("/").to_i
          file_status = [ 404, 406, 422, 500 ].include?(status) ? status : 500
          body = File.read(Rails.public_path.join("#{file_status}.html"))
          [ status, { Rack::CONTENT_TYPE => "text/html; charset=utf-8", Rack::CONTENT_LENGTH => body.bytesize.to_s }, [ body ] ]
        end
      end
    end

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])
    config.middleware.use Rack::Attack
    config.after_initialize do |app|
      app.config.x.booted_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Don't generate system test files.
    config.generators.system_tests = nil
  end
end
