# frozen_string_literal: true
# _plugins/wikipedia.rb
# Only replaces <wiki>…</wiki> substrings; does NOT reserialize the whole page.
require 'nokogiri'
require 'erb'

WIKI_RE = /<wiki\b[^>]*>.*?<\/wiki>/mi
WIKI_ATTRS = %w[lang page section site icon title class id rel target markdown].freeze

def wiki_url_encode(str)
  decoded = str.gsub(/%([0-9A-Fa-f]{2})/) { [$1].pack('H*') }.force_encoding(Encoding::UTF_8)
  decoded = str unless decoded.valid_encoding?
  ERB::Util.url_encode(decoded)
end

Jekyll::Hooks.register [:documents, :pages], :post_render do |doc|
  out = doc.output
  next unless doc.output_ext == '.html' && out&.include?('<wiki')

  default_lang = (doc.site.config.dig('wiki', 'default_lang') || 'fr').to_s
  page_lang    = (doc.data['wiki_lang'] || nil)&.to_s

  doc.output = out.gsub(WIKI_RE) do |match|
    # Parse just the matched fragment
    frag = Nokogiri::HTML5.fragment(match)  # HTML5 parser minimizes weirdness
    node = frag.at_css('wiki')
    # Defensive: if parsing failed, keep original
    next match unless node

    (node.attributes.keys - WIKI_ATTRS).each do |attr|
      TagErrors.warn 'Wiki:', "unknown attribute #{attr.inspect} in #{doc.relative_path}: #{match}"
    end

    text    = (node.inner_html || '').strip
    plain   = node.text.strip
    site    = node['site']&.strip
    site    = 'wikipedia' if site.nil? || site.empty?
    site    = site.downcase
    unless site.match?(/\A[a-z]+\z/)
      TagErrors.warn 'Wiki:', "invalid site #{site.inspect} in #{doc.relative_path}: #{match}"
      site = 'wikipedia'
    end
    page    = node['page']&.strip
    page    = plain if page.nil? || page.empty?
    section = node['section']&.strip
    lang    = [node['lang'], page_lang, default_lang].map { |v| v.to_s.strip }.find { |v| !v.empty? }
    unless lang.match?(/\A[a-z]{2,3}(?:-[a-z0-9]+)*\z/i)
      TagErrors.warn 'Wiki:', "invalid lang #{lang.inspect} in #{doc.relative_path}: #{match}"
      lang = default_lang
    end

    # A '#' inside page= is a section, not part of the title
    if page&.include?('#')
      page, anchor = page.split('#', 2)
      section = anchor if section.nil? || section.empty?
    end

    # If still nothing to link, keep original
    next match if (page.nil? || page.empty?)

    slug = page.tr(' ', '_')
    slug = slug.sub(/\A./, &:upcase) unless site == 'wiktionary'
    slug = wiki_url_encode(slug)
    sect = section && !section.empty? ? "##{wiki_url_encode(section.tr(' ', '_'))}" : ''
    href = "https://#{lang}.#{site}.org/wiki/#{slug}#{sect}"

    label = text.empty? ? ERB::Util.html_escape(page) : text
    icon  = (node['icon'] == 'false') ? '' : %(<i class="fab fa-wikipedia-w"></i> )

    # Build just the replacement link string; do not touch the rest of the page
    attrs = []
    attrs << %(href="#{href}")
    attrs << %(rel="#{node['rel'] || 'noopener'}")
    attrs << %(target="#{node['target'] || '_blank'}")
    attrs << %(title="#{node['title']}") if node['title']
    attrs << %(class="#{node['class']}") if node['class']
    attrs << %(id="#{node['id']}")       if node['id']

    %(<a #{attrs.join(' ')}>#{icon}#{label}</a>)
  end

  if (left = doc.output[/<wiki\b[^>]*>?/i])
    TagErrors.warn 'Wiki:', "unparsed tag #{left.inspect} in #{doc.relative_path}"
  end
end
