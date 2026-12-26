module Administration
  # Printing a template for a person (Fernando, 2026-12-26), from their
  # page: choose it (index), check it filled in with their data (new) and
  # print it (create, recorded). A loan's are in Loans::DocumentPrintsController.
  class DocumentPrintsController < ApplicationController
    before_action :set_person

    def index
      authorize PrivateDocumentPrint, policy_class: PersonDocumentPrintPolicy
      @documents = PrivateDocument.offered_for("person")
      @prints = @person.private_document_prints.of_use("person").of_templates
    end

    def new
      @print = authorize_print build_print(params[:document])
    end

    def create
      @print = authorize_print build_print(params.expect(private_document_print: [ :document_key ])[:document_key])
      if @print.save
        # print=1: the page opens the print dialog once.
        redirect_to administration_person_document_print_path(@person, @print, print: 1), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def show
      @print = authorize_print @person.private_document_prints.of_use("person").includes(:private_document, :user).find(params[:id])
    end

    private
      def set_person
        @person = Person.find(params[:person_id])
      end

      def build_print(key)
        PrivateDocumentPrint.new(private_document: PrivateDocument.templates.where(used_for: "person").find_by!(key: key.to_s), person: @person, user: Current.user)
      end

      def authorize_print(print) = authorize(print, policy_class: PersonDocumentPrintPolicy)
  end
end
