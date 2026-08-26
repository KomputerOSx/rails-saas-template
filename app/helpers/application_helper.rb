module ApplicationHelper
  # Initials for the avatar circle: first letters of first/last name,
  # falling back to the first letter of the email.
  def user_initials(user)
    initials = [ user.first_name, user.last_name ].compact_blank.map { |n| n[0] }.join
    (initials.presence || user.email[0]).upcase
  end

  # Sortable column header link.
  # Toggles direction when already sorting by this column; defaults to asc on first click.
  def sort_link(label, column, current_sort:, current_dir:, turbo_frame: nil)
    active    = current_sort == column
    next_dir  = active && current_dir == "asc" ? "desc" : "asc"
    icon_name = active ? (current_dir == "asc" ? "arrow_upward" : "arrow_downward") : "unfold_more"
    icon_cls  = active ? "opacity-80" : "opacity-30"
    link_data = turbo_frame.present? ? { turbo_frame: turbo_frame } : {}

    link_to(request.query_parameters.merge(sort: column, direction: next_dir),
            class: "flex items-center gap-0.5 hover:text-base-content",
            data: link_data) do
      safe_join([
        content_tag(:span, label),
        content_tag(:span, icon_name,
                    class: "material-symbols-outlined #{icon_cls}",
                    style: "font-size:14px;line-height:1")
      ])
    end
  end
  # Returns a styled paragraph tag with the error message(s) if a field has errors
  def field_errors(object, field)
    return if object.nil? || !object.respond_to?(:errors) || object.errors[field].empty?

    content_tag(:p, class: "text-error text-xs mt-1 font-medium") do
      object.errors[field].to_sentence.capitalize
    end
  end

  # Returns the dynamic classes for input fields when they have validation errors
  def error_class_for(object, field, base_class = "")
    return base_class if object.nil? || !object.respond_to?(:errors) || object.errors[field].empty?
    "#{base_class} error"
  end

  def can_manage_org_members?
    can_remove_org_members? || can_promote_org_members? || can_promote_to_owner? || can_demote_owner?
  end

  def can_remove_org_members?
    current_user.has_permission?("app.members.remove", organization: Current.organization)
  end

  def can_promote_org_members?
    current_user.has_permission?("app.members.promote", organization: Current.organization)
  end

  def can_promote_to_owner?
    current_user.has_permission?("app.members.promote_owner", organization: Current.organization)
  end

  def can_demote_owner?
    current_user.has_permission?("app.members.demote_owner", organization: Current.organization)
  end
end
