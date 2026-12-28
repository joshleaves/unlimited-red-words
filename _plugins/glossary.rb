# frozen_string_literal: true
# Replaces <glossary term="Real Robot">real</glossary> (or <glossary>real</glossary>)
# with an inline glossary term. Definitions come from _data/glossary.yml; the
# tooltip is shown by CSS and JS (see .glossary-term in the stylesheet).
require 'nokogiri'
require 'cgi'

GLOSSARY_RE = /<glossary\b[^>]*>.*?<\/glossary>/mi
GLOSSARY_ATTRS = %w[term markdown].freeze

Jekyll::Hooks.register [:documents, :pages], :post_render do |doc|
  out = doc.output
  next unless doc.output_ext == '.html' && out&.include?('<glossary')

  entries = doc.site.data['glossary'] || []
  markdown = doc.site.find_converter_instance(Jekyll::Converters::Markdown)
  keys_for = lambda do |entry|
    next [] unless entry.is_a?(Hash)
    [entry['term'], *Array(entry['aliases'])].map(&:to_s).reject(&:empty?)
  end
  counter = 0

  doc.output = out.gsub(GLOSSARY_RE) do |match|
    node = Nokogiri::HTML5.fragment(match).at_css('glossary')
    next match unless node

    (node.attributes.keys - GLOSSARY_ATTRS).each do |attr|
      TagErrors.warn 'Glossary:', "unknown attribute #{attr.inspect} in #{doc.relative_path}: #{match}"
    end

    label = node.inner_html.strip
    lookup = node['term'].to_s.strip
    lookup = Nokogiri::HTML5.fragment(label).text.strip if lookup.empty?

    entry = entries.find { |e| keys_for.call(e).include?(lookup) }
    unless entry
      TagErrors.warn 'Glossary:', "unknown term #{lookup.inspect} in #{doc.relative_path}"
      next label
    end

    counter += 1
    tip_id = "glossary-tip-#{counter}"
    label = CGI.escapeHTML(entry['term'].to_s) if label.empty?

    # Definitions are single-paragraph: strip the <p> wrapper from Markdown.
    definition = markdown.convert(entry['definition'].to_s).strip
    definition = definition.sub(%r{\A<p>\s*(.*?)\s*</p>\z}m, '\1')

    %(<span class="glossary-term" role="button" tabindex="0" aria-describedby="#{tip_id}">) +
      %(<span class="glossary-term-label">#{label}</span>) +
      %(<sup class="glossary-mark" aria-hidden="true">?</sup>) +
      %(<span class="glossary-tip" id="#{tip_id}" role="tooltip">) +
      %(<span class="glossary-tip-term">#{CGI.escapeHTML(entry['term'].to_s)}</span>) +
      %(<span class="glossary-tip-def">#{definition}</span></span></span>)
  end

  if (left = doc.output[/<glossary\b[^>]*>?/i])
    TagErrors.warn 'Glossary:', "unparsed tag #{left.inspect} in #{doc.relative_path}"
  end
end
