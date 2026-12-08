module AdminHelper
  # A sidebar link in the admin layout. `section` is the controller path that marks it as the current page.
  def admin_nav_link(label, path, icon_name:, section:)
    current = controller_path == section
    classes = class_names(
      "group flex items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium transition-colors",
      "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blush",
      current ? "bg-white/12 text-white" : "text-cream/75 hover:bg-white/6 hover:text-white"
    )

    link_to path, class: classes, aria: (current ? { current: "page" } : {}) do
      safe_join([ icon(icon_name, classes: "size-5 shrink-0"), label ])
    end
  end
end
