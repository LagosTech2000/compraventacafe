require "rails_helper"

# Plan de gobernanza 2.1 y 8.7.
RSpec.describe "Security headers" do
  it "keeps the app out of other sites' frames and its addresses out of their referrers" do
    get new_session_path
    expect(response.headers["X-Frame-Options"]).to eq("DENY")
    expect(response.headers["Referrer-Policy"]).to eq("same-origin")
    expect(response.headers["Permissions-Policy"] || response.headers["Feature-Policy"]).to include("microphone")
  end

  it "sends the content security policy in report-only mode, with a nonce for the importmap" do
    get new_session_path
    policy = response.headers["Content-Security-Policy-Report-Only"]
    expect(policy).to include("script-src 'self' 'nonce-", "frame-ancestors 'none'", "report-uri /csp_reports")
    nonce = policy[/'nonce-([^']+)'/, 1]
    expect(response.body).to include(%(nonce="#{nonce}"))
  end

  it "takes the browser's reports without a session or a token" do
    post "/csp_reports", params: { "csp-report" => { "blocked-uri" => "https://example.com/x.js" } }.to_json,
                         headers: { "CONTENT_TYPE" => "application/csp-report" }
    expect(response).to have_http_status(:no_content)
  end

  it "tells the browser not to keep pages seen with a session" do
    sign_in create(:user)
    get root_path
    expect(response.headers["Cache-Control"]).to include("no-cache")
  end
end
