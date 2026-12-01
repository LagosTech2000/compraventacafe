# What a password must have (plan de gobernanza 8.2; Fernando, 2026-11-30):
# at least MIN_LENGTH characters with an uppercase letter, a lowercase
# letter, a number and a symbol; not the user's name or email in it; not a
# common password (db/data/common_passwords.yml). That it differs from the
# previous one is checked by User, which has the saved digest.
#
# The same rules run in the browser while typing (password_rules_controller.js,
# shared/_password_rules) for the first five.
module PasswordPolicy
  MIN_LENGTH = 12
  # Name or email parts shorter than this do not count ("Ana" can be in a word).
  MIN_PART = 4

  CHARACTER_RULES = {
    too_short: ->(password) { password.length < MIN_LENGTH },
    no_uppercase: ->(password) { !password.match?(/\p{Lu}/) },
    no_lowercase: ->(password) { !password.match?(/\p{Ll}/) },
    no_digit: ->(password) { !password.match?(/\d/) },
    no_symbol: ->(password) { !password.match?(/[^\p{L}\d]/) }
  }.freeze

  module_function

  # The rules the password breaks, as error keys (errors.messages.password_*).
  def problems(password, name: nil, email: nil)
    password = password.to_s
    found = CHARACTER_RULES.select { |_key, broken| broken.call(password) }.keys
    plain = simplify(password)
    found << :has_personal_data if personal_parts(name, email).any? { plain.include?(it) }
    found << :common if common?(plain)
    found
  end

  # Without case, accents, digits or symbols: "Contraseña-2026!" → "contrasena".
  def simplify(text)
    I18n.transliterate(text.to_s).downcase.gsub(/[^a-z]/, "")
  end

  def personal_parts(name, email)
    words = name.to_s.split(/\s+/) + email.to_s.split("@").first.to_s.split(/[^[:alnum:]]+/)
    words.map { simplify(it) }.select { it.length >= MIN_PART }.uniq
  end

  def common?(plain)
    plain.present? && common_passwords.any? { plain == it || (it.length >= 6 && plain.include?(it) && plain.length <= it.length + 4) }
  end

  def common_passwords
    @common_passwords ||= YAML.load_file(Rails.root.join("db/data/common_passwords.yml")).map { simplify(it) }.to_set.freeze
  end
end
