module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    before_action :require_own_password
    before_action :require_open_system
    after_action :keep_private_pages_out_of_caches
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
      skip_before_action :require_own_password, **options
      skip_before_action :require_open_system, **options
    end

    # Pages a user who must choose a new password can still reach.
    def allow_before_own_password(**options)
      skip_before_action :require_own_password, **options
      allow_while_paused(**options)
    end

    # Pages everyone can still reach while the system is paused.
    def allow_while_paused(**options)
      skip_before_action :require_open_system, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    # An inactive user cannot continue a session that was already open.
    # Each request counts as activity (Presence's recent activity). An
    # expired session (Session::IDLE_TIMEOUT, Session::MAX_AGE) is ended
    # here: the sign-in page says why.
    def find_session_by_cookie
      return unless cookies.signed[:session_id]

      session = Session.joins(:user).merge(User.active).find_by(id: cookies.signed[:session_id])
      return session&.tap(&:seen!) unless session&.expired?

      session.destroy
      cookies.delete(:session_id)
      flash[:alert] = t("sessions.expired")
      nil
    end

    # A user who must choose a new password (User#password_change_required,
    # plan de gobernanza 8.1) sees nothing else until they do: pages, frames
    # and forms go to PasswordChangesController; anything else is refused.
    def require_own_password
      return unless Current.user&.password_change_required?

      if request.format.html? || request.format.turbo_stream?
        redirect_to edit_password_change_path, status: :see_other
      else
        head :forbidden
      end
    end

    # While the system is paused (SystemPause, Fernando, 2026-12-26), only
    # user 1 works: whoever signs the completion contract gets it, to read
    # and sign it; everyone else, the page that says it is paused.
    def require_open_system
      return unless Current.user && SystemPause.holds?(Current.user)
      return head(:forbidden) unless request.format.html? || request.format.turbo_stream?

      flash.keep
      redirect_to CompletionContract.holds?(Current.user) ? completion_contract_path : system_pause_path, status: :see_other
    end

    # A page shown with a session is never kept by a proxy, and the browser
    # asks the server again before showing it from its cache: after signing
    # out, «Atrás» gets the sign-in page (plan de gobernanza 8.7). Not
    # "no-store": Turbo does not prefetch such pages, and instant_click.js
    # needs it. What a controller already marked cacheable (photos) stays.
    def keep_private_pages_out_of_caches
      return unless Current.session && response.media_type.to_s.match?(%r{\Atext/html|turbo-stream|json|csv})
      return if response.headers["Cache-Control"].to_s.include?("max-age=") && !response.headers["Cache-Control"].include?("max-age=0")

      response.headers["Cache-Control"] = "private, no-cache"
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to new_session_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_url
    end

    def start_new_session_for(user)
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip, last_seen_at: Time.current).tap do |session|
        Current.session = session
        cookies.signed[:session_id] = { value: session.id, httponly: true, same_site: :lax, expires: Session::MAX_AGE }
      end
    end

    def terminate_session
      Current.session.destroy
      cookies.delete(:session_id)
    end
end
