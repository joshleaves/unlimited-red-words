# frozen_string_literal: true
# _plugins/youtube.rb
# Only replaces <yt>…</yt> substrings; does NOT reserialize the whole page.
require 'nokogiri'

YT_RE = /<yt\b[^>]*>.*?<\/yt>/mi
YT_ATTRS = %w[video channel playlist time icon title class id rel target markdown].freeze

# Parse a time value: "90", "90s", "1m30s", "18m06", "1h24m03s" or "1:24:03".
# Returns whole seconds, or nil when the value is invalid.
def yt_parse_time(value)
  v = value.strip
  return v.to_i if v.match?(/\A\d+s?\z/)

  if (m = v.match(/\A(?:(\d+):)?(\d+):(\d+)\z/))
    return (m[1] || 0).to_i * 3600 + m[2].to_i * 60 + m[3].to_i
  end

  if v.match?(/[hms]/) && (m = v.match(/\A(?:(\d+)h)?(?:(\d+)m(?:(\d+)s?)?|(\d+)s)?\z/))
    return m[1].to_i * 3600 + m[2].to_i * 60 + (m[3] || m[4]).to_i
  end

  nil
end

Jekyll::Hooks.register [:documents, :pages], :post_render do |doc|
  out = doc.output
  next unless doc.output_ext == '.html' && out&.include?('<yt')

  doc.output = out.gsub(YT_RE) do |match|
    # Parse just the matched fragment
    frag = Nokogiri::HTML5.fragment(match)  # HTML5 parser minimizes weirdness
    node = frag.at_css('yt')
    # Defensive: if parsing failed, keep original
    next match unless node

    (node.attributes.keys - YT_ATTRS).each do |attr|
      TagErrors.warn 'YT:', "unknown attribute #{attr.inspect} in #{doc.relative_path}: #{match}"
    end

    text     = (node.inner_html || '').strip
    video    = node['video']&.strip
    channel  = node['channel']&.strip
    playlist = node['playlist']&.strip
    time     = node['time']&.strip
    video    = nil if video&.empty?
    channel  = nil if channel&.empty?
    playlist = nil if playlist&.empty?
    time     = nil if time&.empty?

    seconds = nil
    # Accept a full YouTube URL in video=, an optional legacy t= suffix, or time="..."
    if video
      url_match = video.match(%r{(?:youtube\.com/(?:watch\?.*?\bv=|shorts/|embed/)|youtu\.be/)([\w-]{11})(.*)\z})
      video = "#{url_match[1]}#{url_match[2]}" if url_match
      id_match = video.match(/\A([\w-]{11})(.*)\z/)
      if id_match
        video = id_match[1]
        tail = id_match[2]
        unless tail.empty?
          tail_t = tail[/(?:\A|[#?&])t=([^&#]+)/, 1]
          if tail_t && tail.match?(/\A[#?&]t=[^&#]+\z/)
            seconds = yt_parse_time(tail_t)
            unless seconds
              TagErrors.warn 'YT:', "invalid t=#{tail_t.inspect} in #{doc.relative_path}: #{match}"
            end
          else
            TagErrors.warn 'YT:', "invalid video suffix #{tail.inspect} in #{doc.relative_path}: #{match}"
          end
        end
      else
        TagErrors.warn 'YT:', "invalid video #{video.inspect} in #{doc.relative_path}: #{match}"
      end
    end

    if time
      if video&.match?(/\A[\w-]{11}\z/)
        seconds = yt_parse_time(time)
        unless seconds
          TagErrors.warn 'YT:', "invalid time #{time.inspect} in #{doc.relative_path}: #{match}"
        end
      else
        TagErrors.warn 'YT:', "time without a valid video in #{doc.relative_path}: #{match}"
      end
    end
    if playlist && !playlist.match?(/\A[\w-]+\z/)
      TagErrors.warn 'YT:', "invalid playlist #{playlist.inspect} in #{doc.relative_path}: #{match}"
    end
    if channel && !channel.match?(/\A@?[\w.-]+\z/)
      TagErrors.warn 'YT:', "invalid channel #{channel.inspect} in #{doc.relative_path}: #{match}"
    end

    # If still nothing to link, keep original
    next match if video.nil? && channel.nil? && playlist.nil?

    sources = { 'video' => video, 'channel' => channel, 'playlist' => playlist }.compact
    if sources.size > 1
      winner = playlist ? 'playlist' : (video ? 'video' : 'channel')
      TagErrors.warn 'YT:', "multiple sources (#{sources.keys.join(', ')}), using #{winner} in #{doc.relative_path}: #{match}"
    end

    href = if playlist
      "https://www.youtube.com/playlist?list=#{playlist}"
    elsif video
      "https://youtu.be/#{video}#{seconds ? "?t=#{seconds}" : ''}"
    else
      "https://www.youtube.com/@#{channel.delete_prefix('@')}"
    end

    label = text.empty? ? (video || playlist || channel) : text
    icon  = (node['icon'] == 'false') ? '' : %(<i class="fab fa-youtube"></i> )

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

  if (left = doc.output[/<yt\b[^>]*>?/i])
    TagErrors.warn 'YT:', "unparsed tag #{left.inspect} in #{doc.relative_path}"
  end
end
