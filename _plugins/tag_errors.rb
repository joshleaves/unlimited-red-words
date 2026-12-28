# frozen_string_literal: true
# Shared error handling for <wiki>, <yt> and <glossary> tags.
# In development, invalid tag usage only logs a warning.
# In production (JEKYLL_ENV=production), the build fails if any tag was invalid.

module TagErrors
  @errors = []

  def self.warn(tag, message)
    @errors << "#{tag} #{message}"
    Jekyll.logger.warn tag, message
  end

  def self.reset!
    @errors = []
  end

  def self.finish!
    return unless Jekyll.env == 'production' && !@errors.empty?

    raise Jekyll::Errors::FatalException,
          "Invalid tag usage (#{@errors.size}):\n" + @errors.map { |e| "  - #{e}" }.join("\n")
  end
end

Jekyll::Hooks.register :site, :pre_render do |_site|
  TagErrors.reset!
end

Jekyll::Hooks.register :site, :post_render do |_site|
  TagErrors.finish!
end
