# Where the browser reports what the Content Security Policy blocked or, in
# report-only mode, would have blocked (config/initializers/content_security_policy.rb).
# Written to the log as "[CSP]", never to the database: anyone can post here.
# The per-IP limit of rack-attack covers it.
class CspReportsController < ActionController::Base
  skip_forgery_protection

  MAX_BYTES = 4.kilobytes

  def create
    Rails.logger.warn("[CSP] #{request.raw_post.to_s.byteslice(0, MAX_BYTES).squish}")
    head :no_content
  end
end
