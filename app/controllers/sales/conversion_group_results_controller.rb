module Sales
  # One result for several processes (client, 2026-12-17: several processes
  # fill one dryer): first the processes are chosen (in process, of the
  # same kind and place), then the result is weighed once and split among
  # them (ConversionGroupResult).
  class ConversionGroupResultsController < ApplicationController
    def new
      authorize CoffeeConversion, :finish?
      @groups = ConversionGroupResult.groups(policy_scope(CoffeeConversion))
      chosen = chosen_conversions
      return if chosen.empty?

      first = chosen.first
      @result = ConversionGroupResult.new(conversions: chosen, finished_at: Time.current.change(sec: 0), output_warehouse_id: first.warehouse_id,
                                          output_humidity_percent: PurchaseDefaults::HUMIDITY_PERCENT.fetch(first.to_state))
    end

    def create
      authorize CoffeeConversion, :finish?
      @result = ConversionGroupResult.new(conversions: chosen_conversions, **result_params.to_h.symbolize_keys)
      @result.user = Current.user

      if @result.save
        close_modal_with notice: t(".success", numbers: @result.conversions.map(&:display_number).to_sentence), fallback: sales_coffee_conversions_path
      else
        @groups = ConversionGroupResult.groups(policy_scope(CoffeeConversion))
        render :new, status: :unprocessable_content
      end
    end

    private
      # The processes marked, each one the user may finish.
      def chosen_conversions
        ids = Array(params[:conversion_ids]).compact_blank
        return [] if ids.empty?

        policy_scope(CoffeeConversion).includes(:warehouse, :output_warehouse, :processing_site).where(id: ids).to_a.each { authorize it, :finish? }
      end

      def result_params
        params.expect(conversion_group_result: %i[ finished_at output_warehouse_id output_gross_weight output_sacks output_humidity_percent output_damage_percent ])
      end
  end
end
