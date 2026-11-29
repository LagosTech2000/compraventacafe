# The satisfaction survey, in the modal (Fernando, 2026-11-29): it opens on
# its own while due (layout, SatisfactionResponse.due_for?), or as a test
# for the main user (?preview=1: nothing is saved).
class SatisfactionSurveysController < ApplicationController
  def show
    authorize :satisfaction_survey
    @preview = preview?
    @response = SatisfactionResponse.new
    @response.items.build
  end

  def create
    authorize :satisfaction_survey
    @preview = preview?
    @response = SatisfactionResponse.new(response_params.merge(user: Current.user))
    if @preview
      @response.validate
      return render(:show, status: :unprocessable_content) if @response.errors.any?

      render :thanks
    elsif @response.save
      render :thanks
    else
      @response.items.build if @response.items.empty?
      render :show, status: :unprocessable_content
    end
  end

  # «Responder después»: not again until tomorrow, for this user.
  def postpone
    authorize :satisfaction_survey
    Current.user.update_column(:survey_postponed_on, Time.zone.today)
    close_modal_with notice: t(".success"), fallback: root_path
  end

  private
    def preview? = params[:preview].present? && policy(:satisfaction_survey).preview?

    def response_params
      params.expect(satisfaction_response: [ :satisfied, :complete, :comments,
                                             { items_attributes: [ %i[kind module_key urgency description] ] } ])
    end
end
