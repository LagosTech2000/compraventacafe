# A task of the manual, with its example (ManualTask).
class ManualTasksController < ApplicationController
  def show
    authorize :manual
    @task = Manual.new(Current.user).task(params[:id]) or raise ActiveRecord::RecordNotFound
  end
end
