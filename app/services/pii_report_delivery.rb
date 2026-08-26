# Delivers a generated PII export (subject access request, pre-erasure
# snapshot, etc.) as a one-time download. Used by Admin::CustomerPiiReportExport
# (the shared export flow for Admin::CustomerErasuresController and
# Admin::SubjectAccessRequestsController) and Admin::CustomerPiiExportsController
# (the token-based download endpoint). See PiiRedactable for the redaction half
# of this pattern, and CustomerPiiLookup for how `records` gets populated.
require "csv"

class PiiReportDelivery
  CACHE_KEY_PREFIX = "pii_report_delivery"
  CONTENT_TYPE = "text/csv"
  EXPIRES_IN = 15.minutes

  def self.store(content:, filename:, report_type:, record_refs: [], search_criteria: {})
    token = SecureRandom.urlsafe_base64(24)

    Rails.cache.write(
      cache_key(token),
      {
        content: content,
        filename: filename,
        report_type: report_type,
        record_refs: record_refs,
        search_criteria: search_criteria,
        content_type: CONTENT_TYPE
      },
      expires_in: EXPIRES_IN
    )

    token
  end

  def self.fetch(token)
    Rails.cache.read(cache_key(token))
  end

  def self.filename(report_type:)
    "#{report_type}-#{Time.current.strftime("%Y%m%d%H%M%S")}.csv"
  end

  # Records can be any mix of model classes registered in
  # CustomerPiiSearch::SEARCHABLE_MODELS - this only assumes `#id`,
  # `#pii_redacted?` (from PiiRedactable) and, optionally, `#organization`.
  def self.csv_string(records)
    CSV.generate do |csv|
      csv << [ "Type", "ID", "Record", "Organization", "Redacted" ]
      records.each do |record|
        csv << [
          record.class.name,
          record.id,
          record.to_s,
          (record.organization.name if record.respond_to?(:organization) && record.organization),
          (record.pii_redacted? if record.respond_to?(:pii_redacted?))
        ]
      end
    end
  end

  def self.cache_key(token) = "#{CACHE_KEY_PREFIX}/#{token}"
end
