# The Asistente de IA (Fernando, 2026-12-02, docs/2026-12-02/PLAN_ASISTENTE_IA.md).
# Conversations and their messages keep the text only while the conversation
# is open; usage keeps no text; a report to the developer keeps the whole
# conversation (the one exception).
class CreateAssistantTables < ActiveRecord::Migration[8.1]
  def change
    create_table :assistant_conversations do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :model_key, null: false, default: "haiku"
      t.datetime :last_message_at, null: false
      t.timestamps
    end

    create_table :assistant_messages do |t|
      t.references :assistant_conversation, null: false, foreign_key: { on_delete: :cascade }
      t.string :role, null: false
      t.text :content, null: false, default: ""
      t.string :screen_key
      t.string :status, null: false, default: "done"
      t.timestamps
    end

    create_table :assistant_usages do |t|
      t.references :user, null: false, foreign_key: true
      t.string :model_id, null: false
      t.string :purpose, null: false
      t.integer :input_tokens, null: false, default: 0
      t.integer :output_tokens, null: false, default: 0
      t.integer :cache_read_tokens, null: false, default: 0
      t.integer :cache_write_tokens, null: false, default: 0
      t.decimal :cost, precision: 12, scale: 6, null: false, default: 0
      t.datetime :created_at, null: false
    end
    add_index :assistant_usages, :created_at

    create_table :assistant_reports do |t|
      t.references :user, null: false, foreign_key: true
      t.string :screen_key
      t.string :screen_title
      t.text :note
      t.text :summary
      t.jsonb :details, null: false, default: {}
      t.text :transcript, null: false, default: ""
      t.string :user_agent
      t.string :app_version
      t.string :status, null: false, default: "pending"
      t.datetime :resolved_at
      t.timestamps
    end
  end
end
