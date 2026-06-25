require_relative 'boot'

begin
  require 'bootsnap/setup'
rescue LoadError
end

require 'rails'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'action_view/railtie'

Bundler.require(:default, Rails.env)

module VectorPoc
  class Application < Rails::Application
    config.load_defaults 7.1
    config.autoload_paths  << Rails.root.join('app/services')
    config.eager_load_paths << Rails.root.join('app/services')
    config.logger = ActiveSupport::Logger.new($stdout)
    config.log_level = :info
  end
end
