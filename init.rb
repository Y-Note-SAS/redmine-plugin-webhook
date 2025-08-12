Rails.autoloaders.main.push_dir File.expand_path('lib', __dir__) # Rails 7 autoload
require_relative 'lib/webhook'

Rails.autoloaders.main.push_dir File.expand_path('lib', __dir__) # Rails 7 autoload
require_relative 'lib/webhook'

Redmine::Plugin.register :webhook do
  name 'Redmine Webhook Plugin'
  author 'Ivan Elfimov'
  description 'A plugin for Redmine which makes callback requests to specified URL when issue changes.'
  version '1.0.0'
  url 'https://github.com/ostrovok-team/redmine-webhook-plugin'
  author_url 'https://github.com/biozz'
  project_module :webhook do
    permission :manage_webhook, :webhook => :webhook
  end
  settings :default => {:empty => true}, :partial => 'settings/webhook/webhook'
end

# Appliquer compatibilité Redmine 6
Rails.application.config.to_prepare do
  require 'webhook/compat_redmine6'
  Webhook::CompatRedmine6.apply!
end

