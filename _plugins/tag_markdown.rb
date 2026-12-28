# frozen_string_literal: true
# Adds kramdown's markdown="span" attribute to <wiki>, <yt> and <glossary>
# opening tags before Markdown conversion. Kramdown then parses their content
# as inline Markdown (e.g. _italics_ inside a tag) without the attribute having
# to be written in every article.

TAG_MARKDOWN_RE = /<(wiki|yt|glossary)\b([^>]*)>/
MARKDOWN_EXTS = %w[.md .markdown .mkdown .mkdn .mkd].freeze

Jekyll::Hooks.register [:documents, :pages], :pre_render do |doc, _payload|
  next unless doc.content.is_a?(String)
  next unless MARKDOWN_EXTS.include?(File.extname(doc.path).downcase)

  doc.content = doc.content.gsub(TAG_MARKDOWN_RE) do |match|
    tag = Regexp.last_match(1)
    attrs = Regexp.last_match(2)
    if attrs.match?(/\bmarkdown\s*=/)
      match
    else
      "<#{tag}#{attrs} markdown=\"span\">"
    end
  end
end
