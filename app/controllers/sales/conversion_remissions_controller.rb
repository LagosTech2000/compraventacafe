module Sales
  # The remission of a process (Fernando, 2026-12-04): the paper that goes
  # with the coffee to the place where it is processed. Numbered apart from
  # the shipments' booklet (its process number); the sacks that went in and,
  # once finished, the ones that came out. Original and copy, each on its
  # own sheet. Who sees the process prints it; nothing is saved.
  class ConversionRemissionsController < ApplicationController
    def show
      @conversion = authorize CoffeeConversion.includes(:processing_site, :warehouse, vehicle: :vehicle_type, driver: :person)
                                              .find(params[:coffee_conversion_id]), :show?
    end
  end
end
