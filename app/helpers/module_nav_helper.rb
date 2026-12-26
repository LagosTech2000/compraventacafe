# A module's bar (shared/_module_nav): the pages used all day as tabs, the
# rest in named groups that open a menu saying what each page is for
# (Fernando, 2026-12-24: «los módulos que tienen muchos submódulos …
# mejor distribuidos»). A group left with one page the user may see is
# just that tab, and an empty one is not there.
#
#   entries: { shipments: path, warehouse: { stock: path, supplies: path } }
module ModuleNavHelper
  # Keeps the pages the block allows.
  def module_nav_entries(entries)
    entries.each_with_object({}) do |(key, value), kept|
      next (kept[key] = value if yield(key)) unless value.is_a?(Hash)

      pages = value.select { |page, _| yield(page) }
      pages.one? ? kept.merge!(pages) : (kept[key] = pages if pages.any?)
    end
  end

  def module_nav_active?(path) = nav_link_class(path).include?("nav-pill-active")
end
