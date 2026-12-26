# The whole system paused for everyone but user 1 (SystemPause, Fernando,
# 2026-12-26), what its page says, and what the client is reminded of: since
# when they use the system and that what they asked for is ready.
class AddPauseToControlSettings < ActiveRecord::Migration[8.1]
  def change
    change_table :control_settings, bulk: true do |t|
      t.datetime :paused_at
      t.string :pause_message
      t.date :first_used_on
      t.boolean :survey_answered_for, null: false, default: false
    end
  end
end
