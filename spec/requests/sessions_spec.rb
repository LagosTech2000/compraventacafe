require "rails_helper"

RSpec.describe "Sessions" do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }

  it "shows the sign-in form in Spanish" do
    get new_session_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(I18n.t("sessions.new.title"))
  end

  it "signs in an active user" do
    sign_in user
    expect(response).to redirect_to(root_url)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "rejects a wrong password" do
    post session_path, params: { email_address: user.email_address, password: "wrong" }
    expect(response).to redirect_to(new_session_path)
    expect(flash[:alert]).to eq(I18n.t("sessions.invalid"))
  end

  it "rejects an inactive user with the same message" do
    inactive = create(:user, :inactive)
    sign_in inactive
    expect(response).to redirect_to(new_session_path)
    expect(flash[:alert]).to eq(I18n.t("sessions.invalid"))
    expect(inactive.sessions).to be_empty
  end

  it "ends an open session once the user is deactivated" do
    sign_in user
    user.update!(active: false)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  describe "lock after failed attempts (SignInThrottle)" do
    def fail_with(email, times: 1)
      times.times { post session_path, params: { email_address: email, password: "wrong" } }
    end

    it "locks the address 15 minutes after 5 failures, even for the right password" do
      fail_with(user.email_address, times: 4)
      expect(flash[:alert]).to eq(I18n.t("sessions.invalid"))
      fail_with(user.email_address)
      expect(flash[:alert]).to eq(I18n.t("sessions.locked", count: 15))
      expect(AuditEvent.where(action: "sign_in_failed").last.details).to eq("locked" => true)

      sign_in user
      expect(response).to redirect_to(new_session_path)
      expect(user.sessions).to be_empty

      travel 15.minutes + 1.second
      sign_in user
      expect(response).to redirect_to(root_url)
    end

    it "doubles the next lock" do
      fail_with(user.email_address, times: 5)
      travel 16.minutes
      fail_with(user.email_address, times: 5)
      expect(flash[:alert]).to eq(I18n.t("sessions.locked", count: 30))
    end

    it "starts over after a success" do
      fail_with(user.email_address, times: 4)
      sign_in user
      delete session_path
      fail_with(user.email_address, times: 4)
      expect(flash[:alert]).to eq(I18n.t("sessions.invalid"))
    end

    it "answers the same for an address nobody uses" do
      fail_with("nadie@example.com", times: 5)
      expect(flash[:alert]).to eq(I18n.t("sessions.locked", count: 15))
    end

    it "does not lock another address" do
      fail_with("nadie@example.com", times: 5)
      sign_in user
      expect(response).to redirect_to(root_url)
    end
  end

  describe "expiry (2 hours without use, 7 days at most)" do
    it "keeps a session that is used" do
      sign_in user
      travel 90.minutes
      get root_path
      expect(response).to have_http_status(:ok)
      travel 90.minutes # 3 hours since signing in, never 2 idle
      get root_path
      expect(response).to have_http_status(:ok)
    end

    it "ends a session after 2 hours without use and says why" do
      sign_in user
      travel Session::IDLE_TIMEOUT + 1.minute
      get root_path
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq(I18n.t("sessions.expired"))
      expect(user.sessions).to be_empty
    end

    it "ends a session 7 days after it started, even if used" do
      sign_in user
      travel Session::MAX_AGE + 1.minute
      user.sessions.update_all(last_seen_at: Time.current) # used a minute ago
      get root_path
      expect(response).to redirect_to(new_session_path)
      # The browser dropped the cookie; the server would refuse it too.
      expect(user.sessions.sole).to be_expired
      expect(Session.unexpired).to be_empty
    end

    it "lets the user sign in again right away" do
      sign_in user
      travel Session::IDLE_TIMEOUT + 1.minute
      get root_path
      sign_in user
      expect(response).to redirect_to(root_url)
    end

    it "gives the cookie an end instead of a permanent one" do
      sign_in user
      cookie = Array(response.headers["Set-Cookie"]).flat_map { it.split("\n") }.find { it.start_with?("session_id=") }
      expires = Time.httpdate(cookie[/expires=([^;]+)/i, 1])
      expect(expires).to be_within(1.minute).of(Session::MAX_AGE.from_now)
    end
  end

  it "requires authentication for the app" do
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "signs out" do
    sign_in user
    delete session_path
    expect(response).to redirect_to(new_session_path)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end
end
