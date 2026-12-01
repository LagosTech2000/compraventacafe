# Plan de gobernanza 8.1 (Fernando, 2026-11-30): every user, the user with
# id 1 too, chooses a new password, following the new rules, the next time
# they sign in. Afterwards only a user an admin creates, or whose password
# an admin resets, has to.
class AddPasswordChangeRequiredToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :password_change_required, :boolean, null: false, default: false
    execute "UPDATE users SET password_change_required = TRUE"
  end

  def down
    remove_column :users, :password_change_required
  end
end
