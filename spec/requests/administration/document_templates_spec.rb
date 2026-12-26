require "rails_helper"

# The templates the admins create (Fernando, 2026-12-26).
RSpec.describe "Document templates" do
  let(:admin) { create(:user, :admin) }
  let(:person) { create(:person, first_names: "Ana", last_names: "Zelaya") }

  def template(**attributes)
    PrivateDocument.create!(title: "Constancia", used_for: "person", body: %(<p>Yo, <span data-variable="person.full_name">x</span></p>), **attributes)
  end

  it "creates one, only an admin" do
    attributes = { private_document: { title: "Constancia", used_for: "person", body: "<p>Hola</p>" } }
    sign_in create(:user).tap { create(:permission, user: it, module_key: "administration", can_read: true, can_create: true) }
    post administration_private_documents_path, params: attributes
    expect(PrivateDocument.templates).to be_empty

    sign_in admin
    get new_administration_private_document_path
    expect(response).to have_http_status(:ok)
    post administration_private_documents_path, params: attributes
    expect(PrivateDocument.templates.sole).to have_attributes(name: "Constancia", used_for: "person", active: true)
  end

  it "prints one for a person, filled in and recorded" do
    document = template
    sign_in admin
    get administration_person_document_prints_path(person)
    expect(response.body).to include("Constancia")
    expect { post administration_person_document_prints_path(person), params: { private_document_print: { document_key: document.key } } }
      .to change(PrivateDocumentPrint, :count).by(1)
    expect(PrivateDocumentPrint.last).to have_attributes(user: admin, person:, loan: nil, body: include("Ana Zelaya"))
  end

  it "does not offer or print one that is off" do
    document = template(active: false)
    sign_in admin
    get administration_person_document_prints_path(person)
    expect(response.body).not_to include("Constancia")
    expect { post administration_person_document_prints_path(person), params: { private_document_print: { document_key: document.key } } }
      .not_to change(PrivateDocumentPrint, :count)
  end

  it "takes no loan data for a person, no repeated name, and leaves the fixed two as they are" do
    template
    expect { template(title: "Otra", body: %(<p><span data-variable="loan.principal">x</span></p>)) }.to raise_error(ActiveRecord::RecordInvalid) if PrivateDocumentVariables::KEYS.include?("loan.principal")
    expect { template(title: "constancia") }.to raise_error(ActiveRecord::RecordInvalid)
    expect(PrivateDocument.fetch("promissory_note").update(active: false)).to be(false)
    expect(PrivateDocument.ordered.map(&:key)).to eq(PrivateDocument::KEYS)
  end

  it "offers a loan's templates from the loan" do
    template(title: "Aviso", used_for: "loan")
    loan = create(:loan, person:)
    sign_in admin
    get loans_loan_path(loan)
    expect(response.body).to include("Otros documentos")
  end
end
