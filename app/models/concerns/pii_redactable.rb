# GDPR-style "right to erasure" support, driven by Admin::CustomerErasuresController
# and Admin::SubjectAccessRequestsController. Those controllers only search
# models registered in CustomerPiiSearch::SEARCHABLE_MODELS (empty by default -
# the template has no PII-bearing domain models). A project that needs this:
#   1. adds a `pii_redacted_at:datetime` column to the model
#   2. includes PiiRedactable and implements #redacted_attributes (the columns
#      to null/mask and their redacted values)
#   3. implements a `.pii_search(first_name:, last_name:, dob:, postcode:,
#      organization_ids:)` class method returning matching, non-redacted records
#      (see CustomerPiiLookup)
#   4. adds the model to CustomerPiiSearch::SEARCHABLE_MODELS
#
# See also PiiReportDelivery for exporting a record's data before/after
# redaction, and SystemPolicy#manage_customer_erasure? / #manage_subject_access?
# for the permission gates those controllers check.
module PiiRedactable
  extend ActiveSupport::Concern

  included do
    scope :not_redacted, -> { where(pii_redacted_at: nil) }
  end

  def pii_redacted?
    pii_redacted_at.present?
  end

  def redact_pii!
    return false if pii_redacted?

    update_columns(redacted_attributes.merge(pii_redacted_at: Time.current))
    true
  end

  private

  # Must return a Hash of { column => redacted_value } for every PII column
  # on the including model, e.g. { first_name: "REDACTED", email: nil }.
  def redacted_attributes
    raise NotImplementedError, "#{self.class} must implement #redacted_attributes"
  end
end
