module ApplicationHelper
  # { account id => balance today } for «Revisar antes de guardar» a payment
  # (payment_review_controller.js).
  def account_balances_for_review = AccountBalance.new.balances.transform_values { it.to_d.round(2).to_f }

  # A form's data with «Revisar antes de guardar» (payment_review_controller.js;
  # client, 2026-12-21: every important money movement is confirmed). Its
  # submit action goes first, so nothing else takes the form as sent.
  #   data: with_payment_review({ controller: "form-validation" }, direction: "in")
  def with_payment_review(data, direction: "out", document_balance: nil, only: nil)
    data.merge(controller: [ data[:controller], "payment-review" ].compact.join(" "),
               action: [ "submit->payment-review#review", data[:action] ].compact.join(" "),
               payment_review_balances_value: account_balances_for_review.to_json,
               payment_review_direction_value: direction,
               payment_review_document_balance_value: document_balance&.to_f,
               payment_review_only_value: only).compact
  end

  def readable_module_keys
    return [] unless Current.user

    AppModule::KEYS.select { |key| Current.user.can?(key, :read) }
  end

  # Whether the user sees a module ("trading": any of its tabs) or one of
  # its submodules ("trading.invoices"). The tabs of each module's bar.
  def can_read?(permission_key) = Current.user.present? && Current.user.can?(permission_key, :read)

  def module_root_path(key)
    public_send("#{key}_root_path")
  end

  # "Detalle" button that opens the record in the app-wide modal.
  # Also opened by a click anywhere on its row (row_link_controller.js).
  def detail_button(path)
    modal_link_to t("shared.detail"), path, class: "btn btn-sm", data: { row_link: true }
  end

  # Link that opens its page in the modal (forms, details). Inside a modal it
  # opens a second one on top; inside a drawer it navigates the drawer itself
  # (its "Atrás" goes back), except a picker, which stacks to keep the form
  # below it. Takes a block for the link's content, like link_to.
  # A work form that asks before its changes are lost (unsaved_changes_controller.js):
  # its fields mark it changed and sending it clears it.
  def unsaved_changes_actions
    "input->unsaved-changes#changed change->unsaved-changes#changed submit->unsaved-changes#saving"
  end

  def modal_link_to(*args, **options, &block)
    path = block ? args.first : args.second
    link_to(*args, **options.merge(data: { **options.fetch(:data, {}), turbo_frame: modal_frame_for(path) }), &block)
  end

  # Link that leaves the modal and loads a full page.
  def page_link_to(label, path, **options)
    link_to label, path, options.merge(data: { **options.fetch(:data, {}), turbo_frame: "_top" })
  end

  # Forms sit on a card on full pages; inside the modal they already do.
  def form_surface_class(extra = "")
    # Wide screens: a form keeps a readable width unless it sets its own.
    width = "max-w-5xl" unless modal_request? || extra.include?("max-w-")
    # In the Christmas season the panel wears a garland (HolidaySeason, .holiday-frame).
    [ (modal_request? ? nil : "panel p-5 sm:p-6"), width, ("holiday-frame" if christmas? && !modal_request?), extra ].compact_blank.join(" ")
  end

  # "Cancelar": closes the modal when inside it, otherwise goes back to `path`.
  # The satisfaction survey opens on its own while due (Fernando,
  # 2026-11-29): on a list or a detail, never over a form being filled.
  def satisfaction_survey_src
    return unless authenticated? && request.get? && action_name.in?(%w[index show]) && controller_name != "satisfaction_surveys"
    return unless SatisfactionResponse.due_for?(Current.user)

    satisfaction_survey_path
  end

  def cancel_button(path, label: t("shared.cancel"))
    if modal_request?
      button_tag label, type: "button", class: "btn", data: { action: "modal#close" }
    else
      link_to label, path, class: "btn"
    end
  end

  # Active on its page and, unless exact, on the pages below it.
  # "EZ" for an avatar: the first letters of two names, or of the first two words.
  def initials(name, last_names = nil)
    words = last_names ? [ name.split.first, last_names.split.first ] : name.split.first(2)
    words.compact.map { |word| word[0] }.join.upcase
  end

  # The initials of a person (first name + last name) or a user.
  def initials_for(record)
    record.is_a?(Person) ? initials(record.first_names.to_s, record.last_names.to_s.presence) : initials(record.name.to_s)
  end

  # A round profile photo (HasPhoto), or the initials when there is none.
  # Decorative: the name beside it carries the meaning.
  def avatar(record, css: "size-8 text-xs")
    if (photo = record.photo_info)
      image_tag profile_photo_path(photo, v: photo.version), alt: "", class: "#{css} shrink-0 rounded-full object-cover", loading: "lazy"
    else
      tag.span initials_for(record), class: "#{css} grid shrink-0 place-items-center rounded-full bg-primary-soft font-bold text-primary", aria: { hidden: true }
    end
  end

  # A name in a list with the person's photo or initials before it (Fernando,
  # 2026-10-18: the same as in the details). The initials are drawn by CSS
  # (.avatar-initials), so the cell's text is only the name.
  def with_avatar(person, name = person.full_name)
    picture = if (photo = person.photo_info)
      image_tag profile_photo_path(photo, v: photo.version), alt: "", class: "size-7 shrink-0 rounded-full object-cover", loading: "lazy"
    else
      tag.span class: "avatar-initials size-7 text-[0.6rem]", data: { initials: initials_for(person) }, aria: { hidden: true }
    end
    tag.span(class: "flex min-w-0 items-center gap-2") { picture + tag.span(name, class: "min-w-0 truncate") }
  end

  # A panel of shared/_tabs: hidden unless it is the one shown first.
  def tab_panel(group, key, selected: false, &)
    tag.section(id: "#{group}-#{key}", role: "tabpanel", aria: { labelledby: "#{group}-tab-#{key}" },
                hidden: !selected, class: "mt-4", data: { tabs_target: "panel" }, &)
  end

  # The left navigation is collapsed to its icons (SidebarState).
  def sidebar_collapsed? = SidebarState.collapsed?(cookies)

  def nav_link_class(path, exact: false)
    active = current_page?(path) || (!exact && request.path.start_with?("#{path}/"))
    active ? "nav-pill nav-pill-active" : "nav-pill"
  end
end
