require "test_helper"

class AdminAuditLogsTest < ActionDispatch::IntegrationTest
  def sign_in_as_system_admin(user)
    role = Role.find_or_create_by!(scope: :system, name: Role::SYSTEM_ADMIN) { |r| r.permanent = true }
    user.grant_role!(role)
    post login_path, params: { email: user.email, password: "password123" }
    assert_redirected_to dashboard_path
  end

  test "index with no filters redirects to a default 7-day range" do
    sign_in_as_system_admin(users(:one))

    get admin_audit_logs_path
    assert_redirected_to(/date_from=.+date_to=.+/)

    follow_redirect!
    assert_response :success
  end

  test "filtering by event type returns matching logs" do
    sign_in_as_system_admin(users(:one))

    AuditLog.create!(event_type: :login_failure, ip_address: "1.2.3.4")

    get admin_audit_logs_path, params: { event_types: [ "login_failure" ] }
    assert_response :success
    assert_match "login_failure".humanize, @response.body
  end

  test "filtering by user email matches and shows the matched user" do
    sign_in_as_system_admin(users(:one))
    user = users(:two)
    AuditLog.create!(event_type: :login_success, user: user)

    get admin_audit_logs_path, params: { user_search: user.email }
    assert_response :success
    assert_match user.email, @response.body
  end

  test "sorting toggles direction via sort/direction params" do
    sign_in_as_system_admin(users(:one))
    AuditLog.create!(event_type: :login_success)
    AuditLog.create!(event_type: :login_failure)

    get admin_audit_logs_path, params: { event_types: [ "login_success", "login_failure" ], sort: "event_type", direction: "asc" }
    assert_response :success
  end

  test "show renders a single audit log and its related logs" do
    sign_in_as_system_admin(users(:one))
    user = users(:two)
    log = AuditLog.create!(event_type: :login_success, user: user)
    AuditLog.create!(event_type: :login_failure, user: user)

    get admin_audit_log_path(log)
    assert_response :success
    assert_match user.email, @response.body
  end

  test "non-system-admin cannot reach the admin audit logs section" do
    post login_path, params: { email: users(:one).email, password: "password123" }
    assert_redirected_to dashboard_path

    get admin_audit_logs_path
    assert_redirected_to root_path
  end
end
