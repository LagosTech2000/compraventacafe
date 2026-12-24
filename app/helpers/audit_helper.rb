module AuditHelper
  def audit_actor(event)
    return event.user&.name || event.user_email || t("administration.audit_events.visitor") if event.action.in?(%w[error rate_limited])

    event.user&.name || event.user_email || t("administration.audit_events.system_actor")
  end

  # "la compra #57 (Ana Demo Uno)"; for a failed sign-in, the email tried.
  def audit_record_phrase(event)
    return event.auditable_label.to_s if event.auditable_type.nil?

    entity = t("administration.audit_events.entities.#{event.auditable_type.underscore}")
    [ entity, ("##{event.auditable_id}" if event.auditable_id), ("(#{event.auditable_label})" if event.auditable_label.present?) ].compact.join(" ")
  end

  def audit_changed_fields(event)
    event.changeset.keys.map { |attribute| audit_attribute_name(event, attribute) }.to_sentence
  end

  def audit_user(event)
    return t("administration.audit_events.system") unless event.user_email

    event.user ? "#{event.user.name} (#{event.user_email})" : event.user_email
  end

  def audit_attribute_name(event, attribute)
    model = event.auditable_type&.safe_constantize
    model ? model.human_attribute_name(attribute) : attribute.humanize
  end

  # Readable value: booleans as Sí/No, closed lists translated, secrets hidden.
  def audit_value(event, attribute, value)
    return t("administration.audit_events.filtered") if value == AuditEvent::FILTERED
    return "—" if value.nil? || value == ""
    return t("administration.audit_events.#{value}") if value == true || value == false
    return value.map { |key, entry| "#{key}: #{entry}" }.join(", ").presence || "—" if value.is_a?(Hash)

    model = event.auditable_type&.safe_constantize
    key = "activerecord.attributes.#{model&.model_name&.i18n_key}.#{attribute}/#{value}"
    model && I18n.exists?(key) ? t(key) : value.to_s
  end

  # One sentence per event, e.g. "Susana Marcia modificó la compra #57
  # (Ana Demo Uno): Precio por libra (L) y Total, el 27/09/2026 a las 15:31:02."
  def audit_sentence(event)
    t("administration.audit_events.sentence.#{event.action}",
      actor: audit_actor(event),
      record: audit_record_phrase(event),
      fields: audit_changed_fields(event),
      date: l(event.created_at.to_date),
      time: l(event.created_at, format: :time_only))
  end

  def audit_action_badge(event)
    variant = { "create" => "badge-success", "destroy" => "badge-danger", "sign_in_failed" => "badge-danger", "error" => "badge-danger", "rate_limited" => "badge-danger" }
    tag.span(event.human_action, class: "badge #{variant.fetch(event.action, "badge-neutral")}")
  end

  # An error's details (ErrorAudit), in a fixed order with Spanish names.
  ERROR_DETAILS = %w[rule status method path controller error message reference params referer user_agent turbo_frame backtrace].freeze
  # A merge's details (PersonMerge).
  MERGE_DETAILS = %w[merged moved roles farms_joined chosen].freeze

  def audit_error_details(event)
    (event.action == "merge" ? MERGE_DETAILS : ERROR_DETAILS).filter_map do |key|
      value = event.details[key]
      value = t("administration.audit_events.rules.#{value}", default: value) if key == "rule"
      [ t("administration.audit_events.details.#{key}"), value ] if value.present?
    end
  end
end
