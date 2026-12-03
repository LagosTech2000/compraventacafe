# The answers of the Asistente de IA as HTML: paragraphs, lists with «1.» or
# «-», and **bold**. Everything is escaped first; nothing else becomes HTML.
module AssistantHelper
  LIST_ITEM = /\A\s*(\d+[.)]|[-•*])\s+/

  def assistant_format(text)
    blocks = text.to_s.strip.split(/\n{2,}/).map do |block|
      lines = block.split("\n").map(&:strip).reject(&:blank?)
      if lines.any? && lines.all? { it.match?(LIST_ITEM) }
        list_tag = lines.first.match?(/\A\d/) ? :ol : :ul
        content_tag(list_tag, safe_join(lines.map { content_tag(:li, assistant_inline(it.sub(LIST_ITEM, ""))) }))
      else
        content_tag(:p, safe_join(lines.map { assistant_inline(it) }, tag.br))
      end
    end
    safe_join(blocks)
  end

  private
    def assistant_inline(line)
      parts = ERB::Util.html_escape(line).to_str.split(/\*\*(.+?)\*\*/)
      safe_join(parts.each_with_index.map { |part, index| index.odd? ? content_tag(:strong, part.html_safe) : part.html_safe }) # rubocop:disable Rails/OutputSafety
    end
end
