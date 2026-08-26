# frozen_string_literal: true

module Admin
  class CustomerErasuresController < BaseController
    include Admin::CustomerPiiOrganizations
    include Admin::CustomerPiiReportExport

    before_action { authorize :system, :manage_customer_erasure?, policy_class: SystemPolicy }

    def new
      @search = CustomerPiiSearch.new
      load_customer_pii_organizations
    end

    def create
      if params[:export].present?
        perform_report_export(report_type: "customer-erasure", audit_event: :customer_pii_report_exported)
      elsif params[:confirm_erasure].present?
        perform_erasure
      else
        perform_search
      end
    end

    private

    def perform_search
      @search = CustomerPiiSearch.new(search_params)
      load_customer_pii_organizations

      if @search.valid?
        @results = @search.lookup
        render :new
      else
        render :new, status: :unprocessable_entity
      end
    end

    def perform_erasure
      unless params[:confirm].present?
        redirect_to new_admin_customer_erasure_path, alert: "Confirm that you understand this action is irreversible."
        return
      end

      records = selected_records
      if records.empty?
        redirect_to new_admin_customer_erasure_path, alert: "No records were redacted. They may already have been erased."
        return
      end

      content = PiiReportDelivery.csv_string(records)
      filename = PiiReportDelivery.filename(report_type: "customer-erasure")
      record_refs = records.map { |record| "#{record.class.name}##{record.id}" }

      redacted = records.select(&:redact_pii!)

      log_audit(
        :customer_pii_redacted,
        metadata: { record_refs: redacted.map { |r| "#{r.class.name}##{r.id}" }, redacted_count: redacted.size }
      )

      @export_token = PiiReportDelivery.store(
        content: content,
        filename: filename,
        report_type: "customer-erasure",
        record_refs: record_refs,
        search_criteria: search_params.to_h
      )
      @search = CustomerPiiSearch.new(search_params)
      load_customer_pii_organizations
      @erasure_complete = true
      flash.now[:notice] = "Redacted PII on #{redacted.size} record(s). Download the pre-erasure snapshot below if needed."
      render :new
    end

    def selected_records
      CustomerPiiSearch::SEARCHABLE_MODELS.flat_map do |model|
        ids = record_refs_for(model)
        next [] if ids.empty?

        model.not_redacted.where(id: ids).to_a
      end
    end

    def record_refs_for(model)
      Array(params[:record_refs]).filter_map do |ref|
        class_name, id = ref.to_s.split("#", 2)
        id if class_name == model.name
      end
    end

    def export_redirect_path
      new_admin_customer_erasure_path
    end
  end
end
