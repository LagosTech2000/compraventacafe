# Groups a producer's uninvoiced purchases into a new invoice. It can be
# paid on the spot: in full ("paid") or in part ("partial", with the amount
# paid now), as a first payment (InvoicePayment), and go in a lot with a
# percent (Fernando, 2026-11-13: «que se pueda asignar el lote desde
# facturar o el porcentaje»; CoffeeBatchInvoice's rules). The price per
# pound of each purchase can be given here (client, 2026-12-18: «en el paso
# de pagar que se pueda poner el precio por factura… pero que también se
# pueda cambiar alguna»); none is invoiced without one. All of it is saved
# or none.
class InvoiceIssuer
  Result = Data.define(:invoice) do
    # After a rollback the record can still look saved: its errors tell.
    def success? = invoice.persisted? && invoice.errors.none?
  end

  PAYMENT_CHOICES = Invoice::PAYMENT_STATUSES

  def initialize(producer:, purchase_ids:, user:, payment_status:, payment_method: nil, paid_on: nil, amount: nil, money_account_id: nil,
                 coffee_batch: nil, batch_percent: nil, prices: {})
    @producer = producer
    @prices = prices.to_h.transform_keys(&:to_s).compact_blank
    @coffee_batch = coffee_batch
    @batch_percent = batch_percent
    @purchase_ids = Array(purchase_ids).compact_blank
    @user = user
    @payment_status = payment_status.presence_in(PAYMENT_CHOICES) || "pending"
    @payment = { payment_method: payment_method.presence, paid_on: paid_on.presence || Time.zone.today, amount: amount.presence,
                 money_account_id: money_account_id.presence }
  end

  def call
    invoice = @producer.invoices.build(created_by: @user, issued_on: Time.zone.today, payment_status: "pending")

    # Its own savepoint: a rejected payment undoes the invoice even when this
    # runs inside another transaction (a bare Rollback there is ignored).
    Invoice.transaction(requires_new: true) do
      # Locking the rows keeps two people from invoicing the same purchase.
      # Only the user's own when they see only theirs (OwnedRecord).
      purchases = @producer.purchases.owned.uninvoiced.where(id: @purchase_ids).lock.includes(:hauler, :farm, :invoice).to_a

      if purchases.size != @purchase_ids.uniq.size
        invoice.errors.add(:purchases, :unavailable)
      elsif !price(purchases, invoice)
        raise ActiveRecord::Rollback
      elsif invoice.update(purchases:) && !(batch(invoice) && pay(invoice))
        raise ActiveRecord::Rollback
      end
    end

    Result.new(invoice)
  end

  private
    # The prices given here, then: every purchase has one. Its errors go on
    # the invoice.
    def price(purchases, invoice)
      purchases.each do |purchase|
        given = @prices[purchase.id.to_s]
        next if given.nil? || (purchase.price_per_pound && BigDecimal(given.to_s, exception: false) == purchase.price_per_pound)
        next if purchase.update(price_per_pound: given)

        purchase.errors.each { |error| invoice.errors.add(:base, I18n.t("trading.invoices.new.price_error", purchase: I18n.l(purchase.purchased_at), message: error.full_message)) }
      end
      invoice.errors.add(:base, :unpriced) if invoice.errors.none? && purchases.any? { !it.priced? }
      invoice.errors.none?
    end

    # Its share in the lot, if one was chosen. Its errors go on the invoice.
    def batch(invoice)
      return true unless @coffee_batch

      @coffee_batch.lock!
      share = @coffee_batch.batch_invoices.create(invoice:, percent: @batch_percent.presence || 100, created_by: @user)
      share.errors.each { |error| invoice.errors.add(:base, I18n.t("trading.invoices.lot_fields.error", batch: @coffee_batch.label, message: error.full_message)) }
      share.persisted?
    end

    # The payment made when invoicing, if any. Its errors go on the invoice,
    # so the form shows them.
    def pay(invoice)
      # Pending, or nothing to pay (its loans took it all, so it is paid as it is).
      if @payment_status == "pending" || !invoice.amount_to_pay.positive?
        invoice.refresh_payment_status!
        return true
      end

      amount = @payment_status == "paid" ? invoice.amount_to_pay : @payment[:amount]
      if @payment_status == "partial" && amount.to_d >= invoice.amount_to_pay
        invoice.errors.add(:base, :partial_not_less)
        return false
      end

      payment = invoice.payments.create(amount:, paid_on: @payment[:paid_on], payment_method: @payment[:payment_method],
                                        money_account_id: @payment[:money_account_id], created_by: @user)
      payment.errors.each { |error| invoice.errors.add(:base, error.full_message) }
      payment.persisted?
    end
end
