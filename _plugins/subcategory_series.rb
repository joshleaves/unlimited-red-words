module Jekyll
  # Generates /categories/série-tv/<format>/ sub-pages, one per meta.format value.
  class SubcategorySeriesGenerator < Generator
    safe true
    priority :low

    SERIES_CATEGORY = '📺 Série TV'

    def generate(site)
      series = site.posts.docs.select { |p| Array(p.data['categories']).include?(SERIES_CATEGORY) }
      groups = series.group_by { |p| p.data.dig('meta', 'format') }
                     .reject { |format, _| format.nil? || format.to_s.empty? }

      groups.each do |format, posts|
        slug = Utils.slugify(format)
        site.pages << SubcategorySeriesPage.new(site, site.source, "categories/série-tv/#{slug}", format, posts)
      end
    end
  end

  class SubcategorySeriesPage < Page
    def initialize(site, base, dir, format, posts)
      @site = site
      @base = base
      @dir = dir
      @name = 'index.html'
      @data = {}
      self.process(@name)
      self.data['layout'] = 'category'
      self.data['title'] = format
      self.data['format'] = format
      self.data['category_title'] = SubcategorySeriesGenerator::SERIES_CATEGORY
      self.data['category_url'] = "/categories/#{Utils.slugify(SubcategorySeriesGenerator::SERIES_CATEGORY)}/"
      self.data['posts'] = posts.sort_by(&:date).reverse
    end
  end
end
