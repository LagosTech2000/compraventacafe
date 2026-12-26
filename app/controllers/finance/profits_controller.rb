module Finance
  # «Utilidad»: what adds and what takes away, each with its switch
  # (ProfitSheet). A switch or a date asks for the figures again as a turbo
  # stream; the ones off stay in ?off= (profit_controller.js), so a live
  # refresh or a reload comes back with the same ones.
  class ProfitsController < ApplicationController
    # By week, month and season (client, 2026-12-18), or two dates.
    PERIODS = %w[today this_week last_week this_month last_month this_season last_season].freeze
    DEFAULT_PERIOD = "this_month".freeze

    def show
      authorize [ :finance, :profit ]
      @period = period
      @sheet = ProfitSheet.new(range: @period.range, off: params[:off].to_s.split(","))
      respond_to do |format|
        format.html
        format.turbo_stream
      end
    end

    private
      # A named period is worked out on each request, so a page left open
      # follows the calendar. Dates never pass today; garbage is this month.
      def period
        from, to = date(:from), date(:to)
        if params[:period].blank? && (from || to)
          to = [ to || Time.zone.today, Time.zone.today ].min
          from, to = [ from || to, to ].minmax
          return ReportPeriod.new("custom", from:, to:)
        end

        ReportPeriod.new(PERIODS.include?(params[:period]) ? params[:period] : DEFAULT_PERIOD)
      end

      def date(key)
        Date.iso8601(params[key].to_s)
      rescue Date::Error
        nil
      end
  end
end
