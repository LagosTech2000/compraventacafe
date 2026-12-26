require "rails_helper"

RSpec.describe "Utilidad" do
  it "is only for administrators, whatever their finance permission" do
    clerk = create(:user).tap { create(:permission, user: it, module_key: "finance", can_read: true) }
    sign_in clerk
    get finance_profit_path
    expect(response).to redirect_to(root_path)
  end

  it "shows every line with its switch, and answers a switch with the figures alone" do
    sign_in create(:user, :admin)
    create(:expense, amount: 512)
    get finance_profit_path
    expect(response).to have_http_status(:ok)
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("#profit-switch-expenses")["checked"]).to be_present
    expect(response.body).to include("512.00")

    get finance_profit_path(off: "expenses"), headers: { "Accept" => "text/vnd.turbo-stream.html" }
    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).to include("turbo-stream")
    expect(response.body).not_to include("<html")
  end

  it "survives dates that are not dates" do
    sign_in create(:user, :admin)
    get finance_profit_path(from: "x", to: "2026-99-99")
    expect(response).to have_http_status(:ok)
  end
end
