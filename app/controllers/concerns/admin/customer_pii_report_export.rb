# frozen_string_literal: true

module Admin
  # Shared "export the current search as a CSV download" flow for
  # Admin::CustomerErasuresController and Admin::SubjectAccessRequestsController.
  #
  # This re-runs the search and streams a fresh CSV directly - it's a separate
  # concern from the post-erasure snapshot (see Admin::CustomerErasuresController
  # #perform_erasure), which stores its CSV via PiiReportDelivery.store instead,
  # since by the time it's shown the underlying records have already been redacted.
  module CustomerPiiReportExport
    extend ActiveSupport::Concern

    private

    def perform_report_export(report_type:, audit_event:)
      @search = CustomerPiiSearch.new(search_params)
      load_customer_pii_organizations

      unless @search.valid?
        flash.now[:alert] = "Fix the search criteria before exporting."
        render :new, status: :unprocessable_entity
        return
      end

      @results = @search.lookup
      if @results.records.empty?
        redirect_to export_redirect_path, alert: "No matching records to export."
        return
      end

      records = @results.records
      content = PiiReportDelivery.csv_string(records)
      filename = PiiReportDelivery.filename(report_type: report_type)
      record_refs = records.map { |record| "#{record.class.name}##{record.id}" }

      log_audit(audit_event, metadata: { record_refs: record_refs, record_count: record_refs.size, report_type: report_type })
      send_data content, filename: filename, type: PiiReportDelivery::CONTENT_TYPE, disposition: "attachment"
    end

    def export_redirect_path
      raise NotImplementedError, "#{self.class} must implement #export_redirect_path"
    end

    def search_params
      params.fetch(:customer_pii_search, {}).permit(:first_name, :last_name, :display_dob, :postcode, organization_ids: [])
    end
  end
end
