# The user manual (Manual): its index by module and the search, which
# answers in a frame as the user types.
class ManualsController < ApplicationController
  def show
    authorize :manual
    @manual = Manual.new(Current.user)
    @query = params[:q].to_s.first(Manual::MAX_QUERY)
    @results = @manual.search(@query) if @query.present?
  end
end
