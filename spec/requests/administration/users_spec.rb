require "rails_helper"

RSpec.describe "Administration::Users" do
  let!(:admin) { create(:user, :admin) }

  def page = Nokogiri::HTML(response.body)

  context "as a non-admin, even with every administration flag" do
    before do
      user = create(:user)
      create(:permission, user: user, module_key: "administration", can_read: true, can_create: true, can_update: true, can_destroy: true)
      sign_in user
    end

    it "cannot list users" do
      get administration_users_path
      expect(response).to redirect_to(root_path)
    end

    it "cannot create users" do
      expect {
        post administration_users_path, params: { user: { email_address: "x@example.com", password: "p", password_confirmation: "p" } }
      }.not_to change(User, :count)
    end
  end

  context "as an admin" do
    before { sign_in admin }

    it "lists users" do
      get administration_users_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(admin.email_address)
    end

    it "shows a permission row for every module and every tab on the new form" do
      get new_administration_user_path
      AppModule::KEYS.each { |key| expect(response.body).to include(CGI.escapeHTML(AppModule.human_name(key))) }
      # Without the tabs of a development quoted apart that is off (PaidFeature).
      expect(page.css("input[type=hidden][name$='[submodule_key]']").map { it["value"] })
        .to eq(AppModule::SUBMODULES.values.flatten - %w[owner_loans])
      expect(page.css("tbody[data-controller='permission-matrix']").size).to eq(AppModule::KEYS.size)
    end

    # Permissions per submodule (Fernando, 2026-11-12).
    it "creates a user with per-submodule permissions" do
      post administration_users_path, params: {
        user: {
          name: "María José Reyes", email_address: "nueva@example.com", password: "Ventas-Sur-2026!", password_confirmation: "Ventas-Sur-2026!", admin: "0",
          permissions_attributes: {
            "0" => { module_key: "trading", submodule_key: "invoices", can_read: "1", can_create: "1", can_update: "0", can_destroy: "0" },
            "1" => { module_key: "trading", submodule_key: "purchases", can_read: "1", can_create: "0", can_update: "0", can_destroy: "0" },
            "2" => { module_key: "farms", submodule_key: "payrolls", can_read: "0", can_create: "0", can_update: "0", can_destroy: "0" }
          }
        }
      }
      expect(response).to redirect_to(administration_users_path)
      user = User.find_by!(email_address: "nueva@example.com")
      expect(user.name).to eq("María José Reyes")
      expect(user.can?("trading.invoices", :create)).to be(true)
      expect(user.can?("trading.purchases", :create)).to be(false)
      expect(user.can?("trading.purchases", :read)).to be(true)
      expect(user.can?("trading.zones", :read)).to be(false)
      expect(user.can?(:farms, :read)).to be(false)
    end

    it "updates an existing user's permissions" do
      user = create(:user)
      permission = create(:permission, user: user, module_key: "loans", submodule_key: "loans", can_read: true)
      patch administration_user_path(user), params: {
        user: { permissions_attributes: { "0" => { id: permission.id, module_key: "loans", submodule_key: "loans", can_read: "0", can_update: "1" } } }
      }
      expect(response).to redirect_to(administration_users_path)
      expect(user.reload.can?("loans.loans", :read)).to be(false)
      expect(user.can?("loans.loans", :update)).to be(true)
    end

    it "shows each user's permissions by tab" do
      user = create(:user)
      create(:permission, user:, module_key: "trading", submodule_key: "invoices", can_read: true)
      get administration_user_path(user)
      row = page.css("tr").find { it.text.include?("Facturas") }
      expect(row.css("td").map { it.text.strip }).to eq([ "Compra de café › Facturas", "✓", "—", "—", "—" ])
    end

    it "shows the edit form with the permission matrix" do
      get edit_administration_user_path(create(:user))
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("can_destroy")
    end

    it "deactivates a user and ends their sessions" do
      user = create(:user)
      user.sessions.create!
      patch administration_user_path(user), params: { user: { active: "0" } }
      expect(user.reload.active?).to be(false)
      expect(user.sessions).to be_empty
    end

    it "refuses to deactivate the last active admin, in Spanish" do
      patch administration_user_path(admin), params: { user: { active: "0" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(CGI.escapeHTML(I18n.t("activerecord.errors.models.user.last_active_admin")))
      expect(admin.reload.active?).to be(true)
    end

    it "refuses to remove admin from the last active admin" do
      patch administration_user_path(admin), params: { user: { admin: "0" } }
      expect(admin.reload.admin?).to be(true)
    end

    it "requires a full name with letters only, in Spanish" do
      post administration_users_path, params: { user: { name: "", email_address: "sin@example.com", password: "Ventas-Sur-2026!", password_confirmation: "Ventas-Sur-2026!" } }
      expect(response.body).to include("Nombre completo no puede estar en blanco")
      patch administration_user_path(create(:user)), params: { user: { name: "Ana 2" } }
      expect(response.body).to include("Nombre completo solo puede tener letras")
    end

    it "shows the name in the list and the navigation" do
      create(:user, name: "Susana Mejía")
      get administration_users_path
      expect(response.body).to include("Susana Mejía")
      expect(Nokogiri::HTML(response.body).at_css("header nav").text).to include(admin.name)
    end

    it "resets a password and ends the user's sessions" do
      user = create(:user)
      user.sessions.create!
      patch reset_password_administration_user_path(user), params: { user: { password: "Otra-Bodega-77!", password_confirmation: "Otra-Bodega-77!" } }
      expect(response).to redirect_to(administration_users_path)
      expect(user.reload.authenticate("Otra-Bodega-77!")).to be_truthy
      expect(user.sessions).to be_empty
      expect(user.password_change_required).to be(true) # temporary: they choose theirs
    end

    it "makes a new user choose their own password on entering" do
      post administration_users_path, params: { user: { name: "Nueva Persona", email_address: "nueva2@example.com",
                                                        password: "Ventas-Sur-2026!", password_confirmation: "Ventas-Sur-2026!", admin: "0" } }
      expect(User.find_by!(email_address: "nueva2@example.com").password_change_required).to be(true)
    end

    it "refuses a weak password and says each thing it lacks" do
      user = create(:user)
      patch reset_password_administration_user_path(user), params: { user: { password: "clave-larga-sin-mas", password_confirmation: "clave-larga-sin-mas" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t("errors.messages.password_no_uppercase"), I18n.t("errors.messages.password_no_digit"))
    end

    it "rejects a blank password reset" do
      user = create(:user)
      patch reset_password_administration_user_path(user), params: { user: { password: "", password_confirmation: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.authenticate(AuthenticationHelpers::PASSWORD)).to be_truthy
    end

    it "rejects a mismatched confirmation" do
      user = create(:user)
      patch reset_password_administration_user_path(user), params: { user: { password: "Una-Bodega-77!", password_confirmation: "otra" } }
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "has no way to delete users: the address only reaches «page not found»" do
      expect(Rails.application.routes.recognize_path(administration_user_path(admin), method: :delete))
        .to include(controller: "errors", action: "not_found")
    end
  end
end
