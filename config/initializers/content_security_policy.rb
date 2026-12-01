# Content Security Policy (plan de gobernanza 2.1 y 8.7): which origins the
# browser may load scripts, styles, images and connections from.
#
# It starts in report-only mode: the browser follows nothing yet, it only
# reports what the policy would have blocked to /csp_reports (written to the
# log as "[CSP]"). Once the log stays quiet in production, set
# CSP_ENFORCE=1 to enforce it.
#
# Scripts only from this app (importmap, vendored libraries) and with the
# nonce; inline style attributes are allowed (Leaflet, Jodit and the views
# use them). Map tiles come from config.x.map_tiles_url.
Rails.application.configure do
  tiles_origin = config.x.map_tiles_url.to_s[%r{\Ahttps://[^/]+}]

  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self
    policy.style_src :self, :unsafe_inline
    policy.img_src :self, :data, :blob, *tiles_origin
    policy.font_src :self, :data
    policy.connect_src :self
    policy.object_src :none
    policy.base_uri :self
    policy.form_action :self
    policy.frame_ancestors :none
    policy.report_uri "/csp_reports"
  end

  # One nonce per session, so pages that Turbo swaps in keep a valid one.
  config.content_security_policy_nonce_generator = ->(request) { request.session.id.to_s.presence || SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[ script-src ]
  config.content_security_policy_nonce_auto = true

  config.content_security_policy_report_only = ENV["CSP_ENFORCE"] != "1"
end
