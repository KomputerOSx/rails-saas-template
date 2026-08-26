require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

# Rails autoloading doesn't reliably pick these up otherwise.
require "rotp"
require "rqrcode"

module Windtunnel
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Loaded early so routes.rb / middleware boot can reference them reliably.
    require Rails.root.join("app/constraints/custom_domain_constraint")
    require Rails.root.join("app/middleware/custom_domain_resolver")
    config.middleware.use CustomDomainResolver

    config.middleware.use Rack::Attack

    # Mission Control Jobs (admin UI at /admin/jobs) authenticates via the
    # app's own Pundit/session auth, not the engine's built-in Basic auth.
    config.mission_control.jobs.base_controller_class = "Admin::MissionControlController"
    config.mission_control.jobs.http_basic_auth_enabled = false
    config.mission_control.jobs.adapters = [ :solid_queue ]

    config.action_dispatch.default_headers = config.action_dispatch.default_headers.merge(
      "Cross-Origin-Opener-Policy" => "same-origin",
      "Cross-Origin-Resource-Policy" => "same-origin",
      "X-Content-Type-Options" => "nosniff",
      "X-Frame-Options" => "DENY"
    )
  end
end
