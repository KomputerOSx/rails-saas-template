# frozen_string_literal: true

# Runs a CustomerPiiSearch against every model registered in
# CustomerPiiSearch::SEARCHABLE_MODELS. Each registered model must:
#   - include PiiRedactable
#   - implement a class method
#       .pii_search(first_name:, last_name:, dob:, postcode:, organization_ids:)
#     returning matching, non-redacted records (an Array or Relation)
#
# With no models registered (the template default) this always returns an
# empty result - the search form/results UI still works end to end, it just
# has nothing to search yet.
class CustomerPiiLookup
  Result = Data.define(:records)

  def self.call(**kwargs) = new(**kwargs).call

  def initialize(organization_ids: [], first_name: nil, last_name: nil, dob: nil, postcode: nil)
    @organization_ids = Array(organization_ids).filter_map { |id| id.presence&.to_i }.uniq
    @first_name = first_name.to_s.strip.presence
    @last_name = last_name.to_s.strip.presence
    @postcode = postcode.to_s.strip.presence
    @dob = dob
  end

  def call
    return Result.new(records: []) unless searchable?

    records = CustomerPiiSearch::SEARCHABLE_MODELS.flat_map do |model|
      model.pii_search(
        first_name: @first_name,
        last_name: @last_name,
        dob: @dob,
        postcode: @postcode,
        organization_ids: @organization_ids
      ).to_a
    end

    Result.new(records: records)
  end

  private

  def searchable?
    return false unless @first_name.present? && @last_name.present?

    @dob.is_a?(Date) || @organization_ids.any?
  end
end
