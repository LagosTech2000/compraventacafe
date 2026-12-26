# The manual on paper (or saved as PDF from the browser), whole or one
# module (?section=trading).
class ManualPrintsController < ApplicationController
  def show
    authorize :manual
    manual = Manual.new(Current.user)
    @sections = params[:section].present? ? [ manual.section(params[:section]) ].compact : manual.sections
    raise ActiveRecord::RecordNotFound if @sections.empty?
  end
end
