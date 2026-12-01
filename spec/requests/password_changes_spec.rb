require "rails_helper"

# Plan de gobernanza 8.1: a user with password_change_required sees only
# «Elige tu contraseña» until they choose a password of their own.
RSpec.describe "Choosing your own password" do
  let(:user) { create(:user, password_change_required: true) }
  let(:new_password) { "Cosecha-Nueva-77!" }

  def choose(password = new_password, confirmation: password, current: AuthenticationHelpers::PASSWORD)
    patch password_change_path, params: { user: { current_password: current, password:, password_confirmation: confirmation } }
  end

  before { sign_in user }

  it "sends every page, frame and form to the change page" do
    get root_path
    expect(response).to redirect_to(edit_password_change_path)
    get trading_purchases_path, headers: { "Turbo-Frame" => "modal" }
    expect(response).to redirect_to(edit_password_change_path)
    get edit_user_setting_path(format: :json)
    expect(response).to have_http_status(:forbidden)
  end

  it "shows the rules on the change page and lets the user sign out" do
    get edit_password_change_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(I18n.t("password_changes.edit.title"), I18n.t("password_rules.uppercase"))
    delete session_path
    expect(response).to redirect_to(new_session_path)
  end

  it "asks for the current password" do
    choose(current: "equivocada")
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.password_change_required).to be(true)
  end

  it "refuses the same password, a weak one or a blank one" do
    choose(AuthenticationHelpers::PASSWORD)
    expect(response.body).to include(I18n.t("errors.messages.password_same_as_before"))
    choose("debil")
    expect(response).to have_http_status(:unprocessable_content)
    choose("")
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.password_change_required).to be(true)
  end

  it "saves it once, ends the other sessions and opens the app" do
    other = user.sessions.create!(last_seen_at: Time.current)
    choose
    expect(response).to redirect_to(root_path)
    expect(user.reload.password_change_required).to be(false)
    expect(user.authenticate(new_password)).to be_truthy
    expect(Session.exists?(other.id)).to be(false)
    get root_path
    expect(response).to have_http_status(:ok)
  end

  it "is not asked of a user who already chose theirs" do
    sign_in create(:user)
    get root_path
    expect(response).to have_http_status(:ok)
  end
end
