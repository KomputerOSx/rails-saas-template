class AddCustomerPiiPermissions < ActiveRecord::Migration[8.1]
  class Permission < ActiveRecord::Base; end
  class Role < ActiveRecord::Base; end
  class RolePermission < ActiveRecord::Base; end

  PERMISSIONS = {
    "system.customer_erasure.manage" => "Redact customer PII on request",
    "system.subject_access.manage" => "Export customer PII for subject access requests"
  }.freeze

  # RbacRegistry (app/models/rbac_registry.rb) only attaches baseline permissions to a role at
  # the moment that role is first created - it never revisits existing roles. These new
  # permissions are added to config/rbac.yml's system_admin role for freshly created databases,
  # but a database that already has a `system_admin` role needs them attached here explicitly
  # (see db/migrate/20260712010001_add_promote_owner_permission.rb for the same pattern).
  def up
    permissions = PERMISSIONS.map do |key, description|
      Permission.find_or_create_by!(key: key) { |p| p.description = description }
    end

    Role.where(scope: "system", name: "system_admin").find_each do |role|
      permissions.each do |permission|
        RolePermission.find_or_create_by!(role_id: role.id, permission_id: permission.id)
      end
    end
  end

  def down
    permissions = Permission.where(key: PERMISSIONS.keys)
    RolePermission.where(permission_id: permissions.select(:id)).delete_all
    permissions.destroy_all
  end
end
