# Templates of their own beside the promissory note and the loan contract
# (Fernando, 2026-12-26; the addendum promises them): their name, whether
# they print for a loan or for a person, and whether they are still offered.
class AddTemplatesToPrivateDocuments < ActiveRecord::Migration[8.1]
  def change
    change_table :private_documents, bulk: true do |t|
      t.string :title
      t.string :used_for, null: false, default: "loan"
      t.boolean :active, null: false, default: true
    end
  end
end
