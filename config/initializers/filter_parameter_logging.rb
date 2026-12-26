# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  # People's identity and contact data never reach the logs (plan de
  # gobernanza 2.3): DNI, RTN, phones and addresses.
  :dni, :rtn, :phone, :address,
  # The completion contract, whole: its text, names, amount and signatures.
  :completion_contract
]
