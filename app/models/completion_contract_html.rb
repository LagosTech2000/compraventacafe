# The text of the completion contract (CompletionContract). It keeps only
# what the PDF can print too, so what the client reads on screen and what
# they download say and look the same: paragraphs, headings, bold, italics,
# underline, alignment, lists and tables.
module CompletionContractHtml
  TAGS = %w[p br div strong b em i u h1 h2 h3 h4 ul ol li table thead tbody tr td th].freeze
  ATTRIBUTES = %w[style].freeze
  ALIGNMENT = /text-align:\s*(left|center|right|justify)/
  BLOCKS = "p, div, h1, h2, h3, h4, ul, ol, table".freeze
  # Bullets and signs Word uses that the PDF's font does not have.
  REPLACEMENTS = { "➢" => "•", "▪" => "•", "●" => "•", "◦" => "•", "‑" => "-", "−" => "-", "\t" => " ",
                   "\u200B" => "", "\u200C" => "", "\u200D" => "", "\uFEFF" => "", "\u2028" => " ", "\u202F" => " ", "\u2009" => " " }.freeze

  module_function

  def sanitize(html)
    clean = Rails::HTML5::SafeListSanitizer.new.sanitize(printable(html), tags: TAGS, attributes: ATTRIBUTES)
    fragment = Nokogiri::HTML5.fragment(clean)
    fragment.css("[style]").each do |node|
      alignment = node["style"][ALIGNMENT, 1]
      alignment ? node["style"] = "text-align: #{alignment}" : node.remove_attribute("style")
    end
    fragment.css("div").each { |node| node.at_css(BLOCKS) ? node.replace(node.children) : node.name = "p" }
    fragment.to_html.strip
  end

  def printable(text) = text.to_s.unicode_normalize(:nfc).gsub(Regexp.union(REPLACEMENTS.keys), REPLACEMENTS)

  # The characters the PDF cannot print, once each.
  def unprintable(text)
    text.to_s.each_char.uniq.reject { |char| char.encode("Windows-1252") && true rescue false }
  end

  def text(html) = Nokogiri::HTML5.fragment(html.to_s).text

  def blank?(html) = text(html).gsub(/[[:space:]]/, "").empty?
end
