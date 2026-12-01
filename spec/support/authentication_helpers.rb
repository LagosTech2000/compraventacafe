module AuthenticationHelpers
  PASSWORD = "Bodega-Norte-42!".freeze

  # Signs out first, like a person switching users: signed in, the sign-in
  # page sends you home (SessionsController#redirect_signed_in).
  def sign_in(user)
    delete session_path if cookies[:session_id].present?
    post session_path, params: { email_address: user.email_address, password: PASSWORD }
    SpecOwner.user = user
  end
end
