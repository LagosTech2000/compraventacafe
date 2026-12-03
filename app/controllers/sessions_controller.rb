class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  allow_before_own_password only: :destroy
  # Signed in already: the sign-in page has nothing to offer, go home.
  before_action :redirect_signed_in, only: %i[ new create ]
  skip_after_action :verify_authorized
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    RateLimitAudit.record(request, rule: "sign_in", period: 3.minutes)
    redirect_to new_session_path, alert: t("sessions.rate_limited")
  }

  def new
  end

  # An address with too many failures waits (SignInThrottle), with the
  # same answer whether it belongs to someone or not.
  def create
    throttle = SignInThrottle.new(params[:email_address])
    return reject_sign_in(throttle, locked: true) if throttle.locked?

    user = User.authenticate_by(params.permit(:email_address, :password))

    if user&.active?
      throttle.reset!
      start_new_session_for user
      AuditEvent.record!(action: "sign_in", auditable: user)
      redirect_to after_authentication_url
    else
      reject_sign_in(throttle, locked: throttle.fail!)
    end
  end

  def destroy
    AuditEvent.record!(action: "sign_out", auditable: Current.user)
    # The assistant's conversation lives only while the session does (Fernando, 2026-12-02).
    AssistantConversation.where(user: Current.user).destroy_all
    terminate_session
    redirect_to new_session_path, status: :see_other
  end

  private
    # A lock is noted in the audit (details "locked"), which the Centro de
    # control lists among the security alerts.
    def reject_sign_in(throttle, locked:)
      AuditEvent.record!(action: "sign_in_failed", label: params[:email_address].to_s.strip.first(254), user: nil,
                         details: locked ? { "locked" => true } : {})
      alert = locked ? t("sessions.locked", count: throttle.minutes_left) : t("sessions.invalid")
      redirect_to new_session_path, alert:
    end

    def redirect_signed_in
      redirect_to root_path if authenticated?
    end
end
