module Administration
  # Documentos privados (Fernando, 2026-10-22): the promissory note and the
  # loan contract, always there, and the templates admins create (Fernando,
  # 2026-12-26). Admins read and edit their text with a rich text editor
  # and variables; they print from a loan (Loans::DocumentPrintsController)
  # or a person's page (Administration::DocumentPrintsController).
  class PrivateDocumentsController < ApplicationController
    before_action :set_document, only: %i[ show edit update ]

    def index
      authorize PrivateDocument
      @documents = PrivateDocument.ordered + PrivateDocument.templates.includes(:updated_by)
    end

    def new
      @document = authorize PrivateDocument.new
    end

    def create
      @document = authorize PrivateDocument.new(template_params.merge(updated_by: Current.user))
      if @document.save
        redirect_to administration_private_document_path(@document), notice: t("administration.private_documents.update.success", name: @document.name)
      else
        render :new, status: :unprocessable_content
      end
    end

    def show
    end

    def edit
    end

    def update
      if @document.update((@document.fixed? ? document_params : template_params).merge(updated_by: Current.user))
        redirect_to administration_private_document_path(@document), notice: t(".success", name: @document.name)
      else
        render :edit, status: :unprocessable_content
      end
    end

    private
      def set_document
        @document = authorize PrivateDocument.fetch(params[:id])
      end

      def document_params
        params.expect(private_document: [ :body, :lock_version ])
      end

      def template_params
        params.expect(private_document: [ :title, :used_for, :active, :body, :lock_version ])
      end
  end
end
