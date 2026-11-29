require "rails_helper"
# The satisfaction survey (Fernando, 2026-11-29): the main user's test saves
# nothing; from 2026-12-07 it opens by itself for the administrators until
# someone answers; «Responder después» leaves it until the next day.
RSpec.describe "Satisfaction survey" do
  include ActiveSupport::Testing::TimeHelpers
  def page = Nokogiri::HTML(response.body)

  it "tests, opens by itself from its day, waits a day when postponed and stops once answered" do
    main = make_data_exporter(create(:user, :admin))
    admin = create(:user, :admin)
    sign_in main
    get satisfaction_survey_path(preview: 1)
    expect(response).to have_http_status(:ok)
    post satisfaction_survey_path(preview: 1), params: { satisfaction_response: { satisfied: "true", complete: "true" } }
    expect(response.body).to include("no se guardó")
    expect(SatisfactionResponse.count).to eq(0)
    get administration_satisfaction_responses_path
    expect(response).to have_http_status(:ok)

    travel_to(Date.new(2026, 12, 6)) { sign_in admin; get root_path; expect(page.at_css("turbo-frame#modal")["src"]).to be_nil }
    travel_to(Date.new(2026, 12, 8)) do
      sign_in admin
      get root_path
      expect(page.at_css("turbo-frame#modal")["src"]).to eq(satisfaction_survey_path)
      post postpone_satisfaction_survey_path
      get root_path
      expect(page.at_css("turbo-frame#modal")["src"]).to be_nil
    end
    travel_to(Date.new(2026, 12, 9)) do
      sign_in admin
      get root_path
      expect(page.at_css("turbo-frame#modal")["src"]).to eq(satisfaction_survey_path)
      post satisfaction_survey_path, params: { satisfaction_response: { satisfied: "true", complete: "false" } }
      expect(response).to have_http_status(:unprocessable_content)
      post satisfaction_survey_path, params: { satisfaction_response: { satisfied: "true", complete: "false", items_attributes: { "0" => { kind: "feature", module_key: "sales", urgency: "high", description: "Que el lote avise cuando falta pesar." } } } }
      expect(response.body).to include("Trabajaremos")
      expect(SatisfactionResponse.sole.items.size).to eq(1)
      get root_path
      expect(page.at_css("turbo-frame#modal")["src"]).to be_nil
    end
    sign_in main
    get administration_satisfaction_responses_path
    expect(response.body).to include("Que el lote avise")
  end
end
