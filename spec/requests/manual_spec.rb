require "rails_helper"

RSpec.describe "Manual" do
  let(:admin) { create(:user, :admin) }

  it "asks to sign in" do
    get manual_path
    expect(response).to redirect_to(new_session_path)
  end

  it "shows the index, every module, every task and the print" do
    sign_in admin
    get manual_path
    expect(response.body).to include("Dar un préstamo en efectivo", manual_task_path("purchase_and_pay"))

    Manual.new(admin).sections.each do |section|
      get manual_section_path(section.key)
      expect(response).to have_http_status(:ok), section.key
    end
    ManualTask.all.each do |task|
      get manual_task_path(task.key)
      expect(response).to have_http_status(:ok), task.key
      expect(response.body).to include(ERB::Util.html_escape(task.title), Rails.application.routes.url_helpers.public_send(task.route))
    end
    get manual_print_path(section: "loans")
    expect(response.body).to include("Dar un préstamo en efectivo")
    expect(response.body).not_to include("Pagar un trabajo por obra")
  end

  it "answers a search, and hides what the user may not open" do
    sign_in create(:user)
    get manual_path(q: "préstamo")
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Dar un préstamo en efectivo")

    [ manual_task_path("cash_loan"), manual_section_path("loans"), manual_print_path(section: "loans"), manual_task_path("nada") ].each do |path|
      get path
      expect(response).to redirect_to(root_path), path
    end
  end
end
