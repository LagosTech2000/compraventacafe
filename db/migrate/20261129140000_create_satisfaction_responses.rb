# The satisfaction survey (Fernando, 2026-11-29): from 2026-12-07 the
# administrators are asked, on entering, whether they are satisfied and
# whether the system is complete, and what is missing, one thing at a time.
# Once someone answers, it shows to nobody else; «Responder después» leaves
# it until the next day (users.survey_postponed_on).
class CreateSatisfactionResponses < ActiveRecord::Migration[8.1]
  def change
    create_table :satisfaction_responses do |t|
      t.references :user, null: false, foreign_key: true
      t.boolean :satisfied, null: false
      t.boolean :complete, null: false
      t.text :comments
      t.timestamps
    end

    create_table :satisfaction_response_items do |t|
      t.references :satisfaction_response, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :module_key, null: false
      t.string :urgency, null: false
      t.text :description, null: false
      t.timestamps
    end

    add_column :users, :survey_postponed_on, :date
  end
end
