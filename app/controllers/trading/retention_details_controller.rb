module Trading
  # «Llenar datos» from the retention receipt: the producer's and the
  # business's empty details in one window. Each part asks its own
  # permission: editing Productores, and Configuración del sitio.
  class RetentionDetailsController < ApplicationController
    before_action :set_details

    def edit
    end

    def update
      if @details.update(producer_attributes: (producer_params if @edits_producer), setting_attributes: (setting_params if @edits_setting))
        # The form below keeps what is typed: it only learns what is still empty.
        close_modal_with notice: t(".success"), fallback: trading_producer_path(@producer, tab: "retentions"),
                         event: "retention:completed", detail: { missing: @details.missing.to_sentence }
      else
        render :edit, status: :unprocessable_content
      end
    end

    private
      def set_details
        @producer = Producer.includes(:person).find(params[:producer_id])
        @edits_producer = policy(@producer).update?
        @edits_setting = policy(SiteSetting.current).update?
        @edits_producer ? authorize(@producer, :update?) : authorize(SiteSetting.current, :update?)
        @details = RetentionDetails.new(@producer, season: season, setting: SiteSetting.instance)
      end

      # The season of the receipt, whose license is asked.
      def season
        year = params[:season_year].to_s
        year.match?(/\A20\d{2}\z/) ? Season.new(year) : Season.current
      end

      def producer_params
        permitted = params.expect(producer: [ :ihcafe_code, person_attributes: %i[id rtn phone department_id municipality_id address_line] ])
        permitted.to_h
      end

      def setting_params
        params.expect(site_setting: [ :owner_name, :rtn, :ihcafe_code, season_licenses: [ season.year.to_s ] ]).to_h
      end
  end
end
