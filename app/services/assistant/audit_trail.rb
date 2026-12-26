module Assistant
  # What the assistant may read of the audit log (Fernando, 2026-12-24: «que
  # tuviera acceso a la auditoría … indicar al usuario por si se hizo algo
  # mal y explicarle cómo puede corregirse»): what was done, by whom, when,
  # what changed, and the errors people ran into. As text, a few events at
  # a time, only when the model asks for it (read_audit).
  #
  # It reads what the user may read (AuditEventPolicy: administrators) and
  # leaves out what the answer never needs, because it goes to an outside
  # service: identity and contact data, passwords, file contents, addresses
  # of the network, and the technical side of an error.
  class AuditTrail
    LIMIT = 15
    MAX_LIMIT = 40
    MAX_CHANGES = 14

    # Of a person or a business: never sent, only that it changed.
    PRIVATE = /dni|rtn|department|municipality|civil_status|occupation|nationality|birth|body|phone|email|address|latitude|longitude|location|ihcafe|license|document_number|account_number|digest|token|template|webauthn|public_key|external_id|credential|photo|logo|user_agent|(\A|_)ip(_|\z)/
    # The same written inside a name or a message: emails, and DNI, RTN or
    # account numbers (13 digits or more, with or without dashes).
    WRITTEN = /\S+@\S+|\d(?:[ -]?\d){12,}/
    # An address nobody asked for (a browser looking for an icon): no screen.
    UNKNOWN_ADDRESS = "ActionController::RoutingError".freeze
    # User 1's own business with the developer.
    DEVELOPER_TYPES = %w[PaidFeature ControlSetting AssistantReport CompletionContract].freeze
    # A failed record's message is written for people; any other is code.
    VALIDATION = "ActiveRecord::RecordInvalid".freeze

    def initialize(user, knowledge)
      @user = user
      @knowledge = knowledge
    end

    # filters: what the model sent (READ_AUDIT's properties); garbage is ignored.
    def read(filters)
      filters = filters.to_h.transform_keys(&:to_s)
      limit = filters["limit"].to_i.then { it.positive? ? [ it, MAX_LIMIT ].min : LIMIT }
      events = narrowed(filters).limit(limit + 1).to_a
      return "No hay nada en la auditoría con esos filtros." if events.empty?

      lines = events.first(limit).map { describe(it) }
      lines << "(Hay más eventos anteriores: acota por fechas, persona o registro si hace falta.)" if events.size > limit
      lines.join("\n").gsub(WRITTEN, "(dato privado)")
    end

    private
      def narrowed(filters)
        scope = AuditEventPolicy::Scope.new(@user, AuditEvent).resolve
        unless @user.data_exporter?
          scope = scope.where("audit_events.auditable_type IS NULL OR audit_events.auditable_type NOT IN (?)", DEVELOPER_TYPES)
        end
        scope = scope.where("audit_events.action <> 'error' OR COALESCE(audit_events.details->>'error', '') <> ?", UNKNOWN_ADDRESS)
        scope = scope.where(user_id: @user.id) if filters["only_mine"] == true
        scope = scope.where(user_id: User.where("name ILIKE ?", "%#{User.sanitize_sql_like(filters["user"].to_s)}%").select(:id)) if filters["user"].present?
        AuditEventFilter.new(from: filters["from"], to: filters["to"], event_action: filters["action"], auditable_type: filters["record_type"],
                             auditable_id: filters["record_id"], q: filters["text"]).apply(scope)
      end

      # "El 24/12/2026 09:42 · Ana modificó la compra #57 (…). Precio: 40 pasó a 42."
      def describe(event)
        return describe_error(event) if event.action == "error"

        changes = event.action == "update" || event.action == "create" ? changes_of(event) : nil
        "- #{helpers.audit_sentence(event)}#{" #{changes}" if changes.present?}"
      end

      def changes_of(event)
        event.changeset.first(MAX_CHANGES).filter_map do |attribute, (before, after)|
          next if after.nil? && event.action == "create"

          name = helpers.audit_attribute_name(event, attribute)
          next "#{name}: (dato privado)" if attribute.match?(PRIVATE)

          after = value(event, attribute, after)
          event.action == "create" ? "#{name}: #{after}" : "#{name}: #{value(event, attribute, before)} pasó a #{after}"
        end.join("; ")
      end

      def value(event, attribute, value) = helpers.audit_value(event, attribute, value).to_s.squish.truncate(120)

      # On which screen, what kind of failure, and what the system told them.
      def describe_error(event)
        details = event.details
        controller, action = details["controller"].to_s.split("#")
        key = Knowledge.screen_key(controller, action) if controller && action
        guide = key && @knowledge.guides[key]
        reason = I18n.t("assistant.audit.errors.#{details["status"]}", default: I18n.t("assistant.audit.errors.other"))
        message = details["message"].to_s.squish.truncate(300) if details["error"] == VALIDATION
        [ "- #{helpers.audit_actor(event)} recibió un error el #{I18n.l(event.created_at.to_date)} a las #{I18n.l(event.created_at, format: :time_only)}",
          ("en «#{guide[:title]}» (guía #{key})" if guide), "→ #{reason}", ("Mensaje: #{message}" if message),
          ("Código de referencia: #{details["reference"]}" if details["reference"]) ].compact.join(" ")
      end

      def helpers = ApplicationController.helpers
  end
end
