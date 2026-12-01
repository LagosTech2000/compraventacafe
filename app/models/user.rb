class User < ApplicationRecord
  include HasPhoto
  include Auditable

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :page_visits, dependent: :delete_all
  # Passkeys of their devices, to sign in with a fingerprint (one more way in).
  has_many :webauthn_credentials, dependent: :destroy
  has_many :permissions, dependent: :destroy
  has_many :saved_reports, dependent: :destroy

  accepts_nested_attributes_for :permissions

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :name, with: ->(value) { value.squish.presence }

  validates :name, presence: true, field_format: :person_name, length: { maximum: 100 }
  validates :email_address, presence: true, uniqueness: true, field_format: :email, length: { maximum: 254 }
  validates :password, field_format: :password, allow_nil: true
  # Only when the password changes: after create the object still holds it.
  validate :password_follows_policy, if: -> { password.present? && will_save_change_to_password_digest? }
  validate :keeps_an_active_admin, on: :update

  # Display settings each user picks for themselves (UserSettingsController):
  # pages opened over the current one show in a centered modal or in a drawer
  # from the right, and the main navigation goes at the top or on the left.
  WINDOW_STYLES = %w[modal drawer].freeze
  NAV_POSITIONS = %w[top left].freeze

  validates :window_style, inclusion: { in: WINDOW_STYLES }
  validates :nav_position, inclusion: { in: NAV_POSITIONS }

  scope :active, -> { where(active: true) }
  scope :active_admins, -> { active.where(admin: true) }

  # Single decision point for permissions. Inactive users can do nothing;
  # admins can do everything; everyone else needs the flag of the submodule
  # ("trading.invoices"), or of any submodule when asked for the module
  # alone ("trading": the module is open to whoever reads any of its tabs).
  def can?(permission_key, action)
    module_key, submodule_key = AppModule.split(permission_key)
    action = action.to_s
    raise ArgumentError, "unknown action: #{action}" unless AppModule::ACTIONS.include?(action)

    return false unless active?
    # A development quoted apart that is off exists only for the data exporter (PaidFeature).
    locked = !data_exporter? && submodule_key && PaidFeature.locked?(permission_key)
    return false if locked
    return true if admin?

    permissions.any? do |permission|
      permission.module_key == module_key && (submodule_key.nil? || permission.submodule_key == submodule_key) &&
        permission.allows?(action) && (data_exporter? || !PaidFeature.locked?("#{permission.module_key}.#{permission.submodule_key}"))
    end
  end

  # Only the user with this id downloads the data backup (the database dump
  # and every table in CSV, Administración → Respaldo) (Fernando, 2026-10-13).
  # Nobody else sees it. The reports' CSV stays with whoever sees the report.
  DATA_EXPORTER_ID = 1

  def data_exporter? = active? && id == DATA_EXPORTER_ID

  def drawer? = window_style == "drawer"
  def side_nav? = nav_position == "left"

  def audit_label
    "#{name} (#{email_address})"
  end

  def permission_for(module_key, submodule_key)
    permissions.detect { |permission| permission.module_key == module_key.to_s && permission.submodule_key == submodule_key.to_s }
  end

  # Builds the missing rows so the permissions form always shows every
  # submodule of every module.
  def build_missing_permissions
    AppModule::SUBMODULES.each do |key, submodules|
      submodules.each do |submodule_key|
        permissions.build(module_key: key, submodule_key:) unless permission_for(key, submodule_key)
      end
    end
    permissions
  end

  # Whether the user must choose a new password before anything else
  # (password_change_required, PasswordChangesController): set for everyone
  # by the migration that added it, and after an admin creates the user or
  # resets the password; cleared when the user picks their own.
  def choose_own_password!
    self.password_change_required = false
  end

  private
    # PasswordPolicy, plus: not the password the user already has.
    def password_follows_policy
      # Length already comes from field_format :password.
      (PasswordPolicy.problems(password, name:, email: email_address) - [ :too_short ]).each { errors.add(:password, :"password_#{it}") }
      errors.add(:password, :password_same_as_before) if same_as_saved_password?
    end

    def same_as_saved_password?
      digest = password_digest_in_database
      digest.present? && BCrypt::Password.new(digest).is_password?(password)
    end

    def keeps_an_active_admin
      was_active_admin = active_in_database && admin_in_database
      return unless was_active_admin && !(active? && admin?)
      return if User.active_admins.where.not(id: id).exists?

      errors.add(:base, :last_active_admin)
    end
end
