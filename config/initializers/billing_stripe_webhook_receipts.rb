# Pay::Webhook rows are destroyed once processed (see Pay::Webhook#process!),
# so without this hook there would be no durable record of which Stripe
# events the app has received. This just logs a receipt alongside Pay's own
# processing - it never interferes with it.
Rails.application.config.to_prepare do
  Pay::Webhook.class_eval do
    after_create_commit :record_billing_stripe_event_receipt, if: -> { processor == "stripe" }

    private

    def record_billing_stripe_event_receipt
      stripe_event_id = event.is_a?(Hash) ? event["id"] : event&.id
      return if stripe_event_id.blank?

      Billing::StripeEventReceipt.record!(
        stripe_event_id: stripe_event_id,
        event_type: event_type,
        received_at: created_at
      )
    end
  end
end
