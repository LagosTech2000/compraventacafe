# A module of the manual: its tasks and the guide of each of its screens.
class ManualSectionsController < ApplicationController
  def show
    authorize :manual
    @section = Manual.new(Current.user).section(params[:id]) or raise ActiveRecord::RecordNotFound
  end
end
