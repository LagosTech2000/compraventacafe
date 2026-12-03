module Assistant
  # What the panel's coins icon says (Fernando, 2026-12-02): only what was
  # spent this month and what is left of the cap. The account's real balance
  # is only in the provider's console.
  module Usage
    module_function

    def spent = Assistant.spent_this_month
    def remaining = Assistant.remaining_this_month

    def tooltip
      I18n.t("assistant.panel.credits", spent: money(spent), remaining: money(remaining), cap: money(Assistant.monthly_cap))
    end

    def money(amount) = ActiveSupport::NumberHelper.number_to_currency(amount, unit: "US$", precision: 2)
  end
end
