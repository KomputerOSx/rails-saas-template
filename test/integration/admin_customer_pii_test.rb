require "test_helper"

class AdminCustomerPiiTest < ActionDispatch::IntegrationTest
  def sign_in_as_system_admin(user)
    role = Role.find_or_create_by!(scope: :system, name: Role::SYSTEM_ADMIN) { |r| r.permanent = true }
    user.grant_role!(role)
    post login_path, params: { email: user.email, password: "password123" }
    assert_redirected_to dashboard_path
  end

  test "system admin can view the customer erasure search page" do
    sign_in_as_system_admin(users(:one))

    get new_admin_customer_erasure_path
    assert_response :success
  end

  test "system admin can view the subject access request search page" do
    sign_in_as_system_admin(users(:one))

    get new_admin_subject_access_request_path
    assert_response :success
  end

  test "searching with valid criteria renders results (empty - no PII models registered)" do
    sign_in_as_system_admin(users(:one))

    organization = Organization.create!(name: "Acme", slug: "acme")

    post admin_customer_erasures_path, params: {
      customer_pii_search: { first_name: "Jane", last_name: "Doe", organization_ids: [ organization.id ] }
    }
    assert_response :success
  end

  test "searching with invalid criteria (no name) re-renders with errors" do
    sign_in_as_system_admin(users(:one))

    post admin_customer_erasures_path, params: { customer_pii_search: { first_name: "", last_name: "" } }
    assert_response :unprocessable_entity
  end

  test "erasure with no selected records redirects with an alert" do
    sign_in_as_system_admin(users(:one))

    post admin_customer_erasures_path, params: { confirm: "1", confirm_erasure: "1" }
    assert_redirected_to new_admin_customer_erasure_path
  end

  test "customer_pii_export with an unknown token 404s" do
    sign_in_as_system_admin(users(:one))

    get admin_customer_pii_export_path("nonexistent-token")
    assert_response :not_found
  end

  test "non-system-admin cannot reach customer erasure or subject access request pages" do
    post login_path, params: { email: users(:one).email, password: "password123" }
    assert_redirected_to dashboard_path

    get new_admin_customer_erasure_path
    assert_redirected_to root_path

    get new_admin_subject_access_request_path
    assert_redirected_to root_path
  end
end
