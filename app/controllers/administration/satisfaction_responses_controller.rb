module Administration
  # The survey's answers and its test (Centro de control, only the main
  # user, Fernando 2026-11-29).
  class SatisfactionResponsesController < ApplicationController
    def index
      authorize :maintenance
      @responses = SatisfactionResponse.includes(:user, :items).order(created_at: :desc)
      @postponed = User.where.not(survey_postponed_on: nil).order(survey_postponed_on: :desc)
    end
  end
end
