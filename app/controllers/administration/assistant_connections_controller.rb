module Administration
  # «Probar conexión» (Fernando, 2026-12-02): asks the API about the
  # assistant's model with the key of the environment. Free: it reads the
  # model's details and writes nothing.
  class AssistantConnectionsController < ApplicationController
    rate_limit_per_user name: "assistant_connection", to: 5, within: 1.minute

    def create
      authorize :assistant, :connection?
      result = test_connection
      redirect_to administration_site_setting_path, **result
    end

    private
      def test_connection
        return { alert: t(".missing") } unless Assistant.configured?

        Assistant.client.models.retrieve(Assistant.model(Assistant::DEFAULT_MODEL).id)
        { notice: t(".success") }
      rescue Anthropic::Errors::AuthenticationError, Anthropic::Errors::PermissionDeniedError
        { alert: t(".bad_key") }
      rescue Anthropic::Errors::APIError
        { alert: t(".failed") }
      end
  end
end
