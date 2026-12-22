# Pays one loan with the money of the producer's invoices still to pay
# (client, 2026-12-21: «que se pueda abonar a un préstamo de un productor
# con una factura pendiente de cobro»; Fernando: by purchase, an amount or
# a % of it, from the loan and from the invoice). The other side of
# PurchaseLoanSettlement (one purchase, several loans): one loan, several
# purchases of one or several invoices.
#
#   settlement = LoanInvoiceSettlement.new(loan:, user:, paid_on:, invoice: nil,
#                                          shares: { purchase_id => { chosen: "1", by: "percent", percent: "50", amount: "" } })
#   settlement.save   # one LoanPayment per chosen purchase, all or none
#
# Each payment is the same "pago con café" (LoanPayment method "coffee",
# pointing to its purchase, no account): its rules stay (LoanPayment
# checks what the purchase still has and what the loan owes). By a %, the
# amount is that % of the purchase's total, rounded to the cent; a % that
# passes what is left only by that rounding takes what is left.
class LoanInvoiceSettlement
  include ActiveModel::Model

  Share = Data.define(:purchase, :chosen, :by, :percent, :amount)

  attr_reader :loan, :invoice, :paid_on, :observations, :payments

  def self.model_name = ActiveModel::Name.new(self, nil, "LoanInvoiceSettlement")

  def initialize(loan:, user:, paid_on: nil, invoice: nil, shares: {}, observations: nil)
    @loan = loan
    @user = user
    @invoice = invoice
    @paid_on = parse_date(paid_on) || Time.zone.today
    @raw_shares = shares.to_h.transform_keys(&:to_i)
    @observations = observations.to_s.strip.presence
    @payments = []
  end

  def person = loan.person

  # What the loan owes on the date of the payment.
  def owed
    @owed ||= loan.balance(as_of: paid_on).total_owed
  end

  # The person's purchases whose money can still go to a loan, by invoice
  # (the newest first): invoiced, the invoice not paid nor voided.
  def invoices
    @invoices ||= purchases.group_by(&:invoice).sort_by { |invoice, _| -invoice.number }
  end

  def purchases
    @purchases ||= begin
      scope = Purchase.active.priced.where(producer: person.producer).where.not(invoice_id: nil)
                      .where(invoice_id: Invoice.unpaid.select(:id))
                      .includes(:loan_payments, :producer, invoice: %i[payments loan_payments])
                      .order(:purchased_at, :id)
      scope = scope.where(invoice_id: invoice.id) if invoice
      person.producer ? scope.to_a.select { it.available_for_loans_loaded.positive? } : []
    end
  end

  def available(purchase) = purchase.available_for_loans_loaded

  def shares
    @shares ||= purchases.map do |purchase|
      raw = @raw_shares[purchase.id] || {}
      raw = raw.to_h.with_indifferent_access
      Share.new(purchase:, chosen: raw[:chosen].to_s == "1", by: raw[:by].to_s == "percent" ? "percent" : "amount",
                percent: parse_number(raw[:percent], 4), amount: amount_for(purchase, raw))
    end
  end

  def chosen_shares = shares.select(&:chosen)

  def total
    chosen_shares.sum(0.to_d) { it.amount.to_d }
  end

  def save
    return false unless valid_request?

    ActiveRecord::Base.transaction do
      loan.lock!
      Purchase.where(id: chosen_shares.map { it.purchase.id }).order(:id).lock.load
      raise ActiveRecord::Rollback unless create_payments
    end
    errors.empty?
  end

  private
    # By a %: that % of the purchase's total; by lempiras: as typed.
    def amount_for(purchase, raw)
      if raw[:by].to_s == "percent"
        percent = parse_number(raw[:percent], 4)
        return nil unless percent&.positive?

        share = (purchase.total * percent / 100).round(2)
        left = available(purchase)
        share > left && share - left <= 0.01 ? left : share
      else
        parse_number(raw[:amount], 2)
      end
    end

    def valid_request?
      errors.add(:base, :unknown_purchase) if (@raw_shares.select { |_, raw| raw.to_h.with_indifferent_access[:chosen].to_s == "1" }.keys - purchases.map(&:id)).any?
      errors.add(:base, :nothing_to_pay) if chosen_shares.empty?
      chosen_shares.each do |share|
        number = share.purchase.id
        if !share.amount&.positive?
          errors.add(:base, :empty_share, number:)
        elsif share.amount > available(share.purchase)
          errors.add(:base, :over_purchase, number:, available: money(available(share.purchase)))
        end
      end
      # Together, never over what each invoice still has to pay out.
      chosen_shares.group_by { it.purchase.invoice }.each do |invoice, group|
        sum = group.sum(0.to_d) { it.amount.to_d }
        errors.add(:base, :over_invoice, number: invoice.display_number, due: money(invoice.balance_due)) if sum > invoice.balance_due
      end
      errors.add(:base, :over_loan, owed: money(owed)) if errors.empty? && total > owed
      errors.empty?
    end

    def create_payments
      chosen_shares.each do |share|
        payment = loan.payments.create(paid_on:, amount: share.amount, payment_method: LoanPayment::COFFEE, purchase: share.purchase,
                                       observations:, created_by: @user)
        payment.errors.full_messages.each do |message|
          errors.add(:base, :purchase_error, number: share.purchase.id, detail: message)
        end
        @payments << payment
      end
      errors.empty?
    end

    def parse_number(value, decimals)
      text = value.to_s.delete(",").strip
      text.empty? ? nil : BigDecimal(text).round(decimals)
    rescue ArgumentError
      nil
    end

    def parse_date(value)
      value.is_a?(Date) ? value : Date.iso8601(value.to_s)
    rescue Date::Error
      nil
    end

    def money(value)
      ActiveSupport::NumberHelper.number_to_currency(value)
    end
end
