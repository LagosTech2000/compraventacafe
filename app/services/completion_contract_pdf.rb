require "prawn"
require "prawn/table"

# The completion contract as a PDF (Fernando, 2026-12-24): its text, both
# signatures, the payment, and the record of each signature (when, from
# where and its seal). Without all of it, it says so at the top, so a copy
# downloaded halfway is never taken for the final one.
#
#   CompletionContractPdf.new(contract).render   # => the bytes
class CompletionContractPdf
  Prawn::Fonts::AFM.hide_m17n_warning = true

  MARGIN = 64
  BODY_SIZE = 11
  HEADINGS = { "h1" => 15, "h2" => 13, "h3" => 12, "h4" => 11 }.freeze
  INLINE = { "strong" => "b", "b" => "b", "em" => "i", "i" => "i", "u" => "u" }.freeze
  MUTED = "555555"
  SIGNATURE_WIDTH = 210

  def initialize(contract)
    @contract = contract
    @pdf = Prawn::Document.new(page_size: "LETTER", margin: MARGIN, compress: true,
                               info: { Title: contract.title, CreationDate: contract.developer_signed_at || contract.client_signed_at || Time.current })
    @pdf.font "Times-Roman", size: BODY_SIZE
    @pdf.default_leading 3
  end

  def self.file_name(contract)
    state = contract.voided? ? "anulado" : { 1 => "borrador", 4 => "firmado" }.fetch(contract.step, "firmado-por-el-cliente")
    "contrato-de-finalizacion-#{state}.pdf"
  end

  def render
    notice
    pdf.text contract.title, size: 15, style: :bold, align: :center
    pdf.move_down 12
    blocks(Nokogiri::HTML5.fragment(contract.body))
    signatures
    record if contract.client_signed?
    footer
    pdf.render
  end

  private
    attr_reader :contract, :pdf

    def t(key, **) = I18n.t("completion_contracts.pdf.#{key}", **)

    def notice
      return if contract.completed?

      key = contract.voided? ? "voided" : (contract.client_signed? ? "pending_developer" : "draft")
      pdf.text t("notice.#{key}"), size: 10, style: :bold, align: :center, color: "A33A00"
      pdf.move_down 10
    end

    # Paragraphs, headings, lists and tables; loose text is a paragraph.
    def blocks(container)
      loose = +""
      flush = -> { paragraph(loose); loose = +"" }
      container.children.each do |node|
        case node.name
        when "p" then flush.call; paragraph(inline(node), align: alignment(node))
        when *HEADINGS.keys
          flush.call
          pdf.move_down 4
          paragraph("<b>#{inline(node)}</b>", align: alignment(node, :left), size: HEADINGS[node.name])
        when "ul", "ol" then flush.call; list(node)
        when "table" then flush.call; table(node)
        else loose << inline_node(node)
        end
      end
      flush.call
    end

    def paragraph(text, align: :justify, size: BODY_SIZE)
      return if text.gsub(/<[^>]+>|[[:space:]]/, "").empty?

      pdf.text(text.strip, inline_format: true, align:, size:)
      pdf.move_down 7
    end

    def list(node, level = 0)
      node.element_children.select { it.name == "li" }.each.with_index(1) do |item, position|
        nested, own = item.children.partition { %w[ul ol].include?(it.name) }
        text = own.map { inline_node(it) }.join.strip
        pdf.indent(14 + level * 14) do
          unless text.empty?
            pdf.float { pdf.text(node.name == "ol" ? "#{position}." : "•") }
            pdf.indent(18) { pdf.text text, inline_format: true, align: :justify }
            pdf.move_down 3
          end
        end
        nested.each { list(it, level + 1) }
      end
      pdf.move_down 5 if level.zero?
    end

    def table(node)
      rows = node.css("tr").map { |row| row.element_children.map { |cell| { content: cell_text(cell), inline_format: true } } }.reject(&:empty?)
      return if rows.empty?

      columns = rows.map(&:size).max
      rows.each { |row| row << { content: "" } while row.size < columns }
      table = pdf.make_table(rows, width: pdf.bounds.width, cell_style: { size: 10, padding: [ 4, 6 ], border_width: 0.5 })
      # Whole on the next page rather than cut in two.
      pdf.start_new_page if table.height > pdf.cursor && table.height < pdf.bounds.height
      table.draw
      pdf.move_down 10
    end

    def cell_text(cell)
      text = inline(cell).strip
      cell.name == "th" ? "<b>#{text}</b>" : text
    end

    def inline(node) = node.children.map { inline_node(it) }.join

    def inline_node(node)
      return ERB::Util.html_escape(node.text.gsub(/[ \r\n]+/, " ")).to_str.gsub("&#39;", "'").gsub("&quot;", '"') if node.text?
      return "\n" if node.name == "br"

      text = inline(node)
      tag = INLINE[node.name]
      next_line = %w[p li tr div].include?(node.name) ? "\n" : ""
      tag ? "<#{tag}>#{text}</#{tag}>" : "#{text}#{next_line}"
    end

    def alignment(node, default = :justify) = (node["style"].to_s[CompletionContractHtml::ALIGNMENT, 1] || default).to_sym

    # Side by side, each over its name; kept together on one page.
    def signatures
      pdf.start_new_page if pdf.cursor < 150
      pdf.move_down 20
      top = pdf.cursor
      signature_block(0, top, contract.developer_signature, "developer", contract.developer_name, contract.developer_dni)
      signature_block(pdf.bounds.width - SIGNATURE_WIDTH, top, contract.client_signature, "client", contract.client_name, contract.client_dni)
      pdf.move_cursor_to top - 125
    end

    def signature_block(left, top, strokes, party, name, dni)
      pdf.bounding_box([ left, top ], width: SIGNATURE_WIDTH, height: 125) do
        draw(strokes) if strokes
        pdf.stroke_color "000000"
        pdf.line_width 0.7
        pdf.stroke_horizontal_line 0, SIGNATURE_WIDTH, at: 50
        pdf.move_cursor_to 45
        pdf.text t(party), style: :bold, size: 10, align: :center
        pdf.text name.to_s, size: 10, align: :center
        pdf.text t("dni", dni: self.class.grouped_dni(dni)), size: 10, align: :center if dni
      end
    end

    # The points come from the top left; the PDF counts from the bottom.
    def draw(strokes)
      scale = SIGNATURE_WIDTH / DrawnSignature::WIDTH.to_f
      pdf.save_graphics_state do
        pdf.line_width 1.3
        pdf.cap_style :round
        pdf.join_style :round
        pdf.stroke_color "14213D"
        strokes.each do |stroke|
          points = stroke.map { |x, y| [ x * scale, 52 + (DrawnSignature::HEIGHT - y) * scale ] }
          points << [ points[0][0] + 0.5, points[0][1] ] if points.size == 1
          pdf.stroke do
            pdf.move_to points.first
            points.drop(1).each { pdf.line_to it }
          end
        end
      end
    end

    def record
      rows = [ [ t("record.client_signed"), moment(contract.client_signed_at) ],
               [ t("record.from"), origin(contract.client_ip, contract.client_device) ],
               [ t("record.seal"), contract.client_seal ] ]
      if contract.paid?
        rows << [ t("record.paid"), [ money(contract.amount), I18n.l(contract.paid_on, format: :long_plain), CompletionContract.human_attribute_name("payment_method/#{contract.payment_method}"),
                                      contract.payment_reference ].compact.join(" · ") ]
      end
      if contract.completed?
        rows.push([ t("record.developer_signed"), moment(contract.developer_signed_at) ],
                  [ t("record.from"), origin(contract.developer_ip, contract.developer_device) ], [ t("record.seal"), contract.final_seal ])
      end
      rows << [ t("record.void"), contract.void_reason ] if contract.voided?
      pdf.start_new_page if pdf.cursor < 60 + rows.size * 24
      pdf.move_down 14
      pdf.text t("record.title"), style: :bold, size: 10
      pdf.move_down 4
      pdf.table(rows.map { |row| row.map { printable(it) } }, width: pdf.bounds.width, column_widths: { 0 => 130 },
                cell_style: { size: 8, padding: [ 3, 5 ], border_width: 0.3, text_color: MUTED })
      pdf.move_down 4
      pdf.text t("record.help"), size: 8, color: MUTED
    end

    def footer
      pdf.number_pages t("page"), at: [ 0, -24 ], width: pdf.bounds.width, align: :center, size: 8, color: MUTED
    end

    def moment(time) = I18n.l(time.in_time_zone, format: :long)
    def money(amount) = ActiveSupport::NumberHelper.number_to_currency(amount)
    def origin(ip, device) = [ ip, device ].compact_blank.join(" · ")
    # What a browser says of itself may bring anything.
    def printable(text) = text.to_s.encode("Windows-1252", invalid: :replace, undef: :replace, replace: "?").encode("UTF-8")

    def self.grouped_dni(dni) = dni.to_s.sub(/\A(\d{4})(\d{4})(\d{5})\z/, '\1-\2-\3')
end
