# frozen_string_literal: true

module Admin
  module CustomerPiiOrganizations
    extend ActiveSupport::Concern

    private

    def load_customer_pii_organizations
      @organizations = Organization.order(:name)
    end
  end
end
