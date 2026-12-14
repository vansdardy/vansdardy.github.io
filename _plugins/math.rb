# frozen_string_literal: true

# LaTeX in Markdown, written the usual way:
#
#   inline:   $x^2$
#   display:  $$ on its own line, the formula, then $$ on its own line
#             (blank lines around it are NOT needed), or $$ ... $$ alone on a line
#
# kramdown (Jekyll's Markdown engine) only protects math written as $$...$$, and
# only treats it as a display block when blank lines separate it from the text.
# This hook rewrites the Markdown just before kramdown sees it, so single-$ math
# isn't mangled (underscores, asterisks, backslashes) and display blocks always
# come out as blocks. kramdown then emits \( \) and \[ \], which KaTeX (loaded by
# _layouts/default.html only on pages that contain math) turns into formulas.
#
# Code is left alone (fenced blocks and `inline code`). Prices like "$5 and $10"
# are not treated as math (a closing $ can't follow a space); to force a literal
# dollar sign anywhere, write \$.
module SiteMath
  MARKDOWN_EXT = %w[.md .markdown .mkd .mkdn].freeze
  FENCE = /\A\s*(```|~~~)/
  # Pandoc's rule: opening $ not followed by a space, closing $ not preceded by
  # a space and not followed by a digit.
  INLINE = /(?<![\\$])\$(?![\s$])((?:\\.|[^$\\\n])+?)(?<![\s\\])\$(?![$\d])/
  CODE_OR_INLINE = /(`+).*?\1|#{INLINE}/

  module_function

  def transform(text)
    out = []
    in_fence = false
    in_display = false

    text.split(/\r?\n/, -1).each do |line|
      s = line.strip
      if in_fence
        out << line
        in_fence = false if line.match?(FENCE)
      elsif in_display
        out << line
        if s.end_with?("$$")
          out << ""
          in_display = false
        end
      elsif line.match?(FENCE)
        in_fence = true
        out << line
      elsif s.start_with?("$$")
        out << ""
        out << line
        if s.length > 2 && s.end_with?("$$") # one-line $$ ... $$
          out << ""
        else
          in_display = true
        end
      else
        out << line.gsub(CODE_OR_INLINE) { Regexp.last_match(1) ? Regexp.last_match(0) : "$$#{Regexp.last_match(2)}$$" }
      end
    end

    out.join("\n")
  end
end

Jekyll::Hooks.register [:documents, :pages], :pre_render do |doc|
  ext = doc.respond_to?(:extname) ? doc.extname : doc.ext
  next unless SiteMath::MARKDOWN_EXT.include?(ext.to_s.downcase)
  next unless doc.content&.include?("$")

  doc.content = SiteMath::transform(doc.content)
end
