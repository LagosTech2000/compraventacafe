# «Elige tu contraseña» (plan de gobernanza 8.1; Fernando, 2026-11-30): a
# user with password_change_required lands here after signing in and cannot
# open anything else (Authentication#require_own_password) until they choose
# a password that follows PasswordPolicy. Their other sessions end; this one
# stays.
class PasswordChangesController < ApplicationController
  allow_before_own_password
  before_action :set_user

  def edit
  end

  def update
    @user.assign_attributes(password_params.except(:current_password))
    @user.password_challenge = password_params[:current_password].to_s
    @user.errors.add(:password, :blank) if password_params[:password].blank?
    @user.choose_own_password!

    if @user.errors.none? && @user.save
      @user.sessions.where.not(id: Current.session.id).destroy_all
      redirect_to root_path, notice: t(".success")
    else
      @user.password_change_required = true
      render :edit, status: :unprocessable_content
    end
  end

  private
    def set_user
      @user = authorize Current.user, policy_class: UserSettingPolicy
    end

    def password_params
      params.expect(user: [ :current_password, :password, :password_confirmation ])
    end
end
