module Billing
  # Filters/paginates the Billing::StripeEventReceipt log for Admin::WebhookEventsController.
  #
  # "Pending" here means the underlying Pay::Webhook row hasn't been destroyed
  # yet (Pay destroys it once processed - see Pay::Webhook#process!), so it's
  # still available to inspect or still awaiting/failing processing.
  class WebhookEventSearch
    PER_PAGE = 50

    Result = Data.define(:webhook_events, :filter_params, :filters_applied, :pending_pay_webhook_ids)

    def self.call(params) = new(params).call

    def initialize(params)
      @params = params
    end

    def call
      scope = StripeEventReceipt.order(received_at: :desc)
      scope = scope.where(event_type: event_type) if event_type.present?
      scope = scope.where(received_at: date_from..) if date_from
      scope = scope.where(received_at: ..date_to) if date_to

      Result.new(
        webhook_events: scope.page(params[:page]).per(PER_PAGE),
        filter_params: filter_params,
        filters_applied: filter_params.any? { |_, v| v.present? },
        pending_pay_webhook_ids: pending_pay_webhook_ids
      )
    end

    private

    attr_reader :params

    def event_type = params[:event_type].to_s.strip.presence

    def date_from
      Time.zone.parse(params[:date_from].to_s)
    rescue ArgumentError
      nil
    end

    def date_to
      Time.zone.parse(params[:date_to].to_s)
    rescue ArgumentError
      nil
    end

    def filter_params
      {
        event_type: params[:event_type].to_s.strip,
        date_from: params[:date_from].to_s.strip,
        date_to: params[:date_to].to_s.strip
      }
    end

    # Pay::Webhook#event is a raw JSON hash (see Pay::Webhook#rehydrated_event),
    # so there's no indexed column to query by Stripe event id - load the
    # (small) set of still-pending Stripe webhooks and map them in Ruby.
    def pending_pay_webhook_ids
      Pay::Webhook.where(processor: "stripe").each_with_object({}) do |webhook, map|
        stripe_event_id = webhook.event.is_a?(Hash) ? webhook.event["id"] : nil
        map[stripe_event_id] = webhook.id if stripe_event_id
      end
    end
  end
end
