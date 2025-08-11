# Redmine 6 + Ruby 3.3 compatibilité pour redmine-plugin-webhook
require 'net/http'

module Webhook
  module CompatRedmine6
    def self.apply!
      # Patch User pour ajouter identity_url manquant
      unless User.method_defined?(:identity_url)
        User.class_eval do
          def identity_url
            h     = Rails.application.routes.url_helpers
            host  = Setting.host_name.presence
            proto = (Setting.respond_to?(:protocol) ? Setting.protocol : 'http')
            host ? h.user_url(self, host: host, protocol: proto) : h.user_path(self)
          end
        end
      end

      # Étend le listener pour gérer création d'issue et HTTPS
      if defined?(Webhook::WebhookListener)
        Webhook::WebhookListener.class_eval do
          def controller_issues_new_after_save(context = {})
            return if skip_webhooks(context)
            issue   = context[:issue]
            project = issue.project
            return unless project.module_enabled?('webhook')

            controller = context[:controller]
            payload = {
              payload: {
                action: 'created',
                issue:  Webhook::IssueWrapper.new(issue).to_hash,
                journal: nil,
                url:    controller.issue_url(issue)
              }
            }.to_json
            post(payload)
          end

          def post(request_body)
            Thread.start do
              begin
                url = Setting.plugin_webhook['url'].to_s.strip
                raise 'Url is not defined for webhook plugin' if url.empty?
                uri = URI(url)

                headers = {
                  'Content-Type'   => 'application/json',
                  'X-Redmine-Event'=> 'Edit Issue'
                }
                req = Net::HTTP::Post.new(uri, headers)
                req.body = request_body

                Net::HTTP.start(
                  uri.hostname, uri.port,
                  use_ssl: (uri.scheme == 'https'),
                  open_timeout: 5, read_timeout: 10
                ) { |http| http.request(req) }
              rescue => e
                Rails.logger.error("[webhook] post failed: #{e.class}: #{e.message}")
              end
            end
          end
        end
      end
    end
  end
end

